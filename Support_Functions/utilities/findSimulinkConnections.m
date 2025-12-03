% findSimulinkConnections.m
% -------------------------------------------------------------------------
% Finds connectivity between named blocks (e.g., your TTT components)
% in a Simulink model—even when they sit in different subsystems—by
% running a BFS over port<->line relationships.
% -------------------------------------------------------------------------
function adjacencyMatrix = findSimulinkConnections(modelName, blockShortNames)
    % 1) Load model if not already
    if ~bdIsLoaded(modelName)
        load_system(modelName);
    end

    % 2) Map each short name to its full path
    allBlocks = find_system(modelName, 'SearchDepth', Inf, 'Type', 'Block');
    shortToFull = containers.Map();
    for i = 1:numel(allBlocks)
        [~, s] = fileparts(allBlocks{i});
        if ismember(s, blockShortNames)
            shortToFull(s) = allBlocks{i};
        end
    end

    % 3) Gather every line in the model
    lines = find_system(modelName, 'FindAll','on','Type','line');

    connectionPairs = {};

    % 4) For each line: trace its source port and each destination port
    for li = 1:numel(lines)
        srcPort = get_param(lines(li), 'SrcPortHandle');
        dstPorts = get_param(lines(li), 'DstPortHandle');
        if srcPort < 0 || isempty(dstPorts)
            continue;
        end

        srcName = tracePort(srcPort, blockShortNames);
        for k = 1:numel(dstPorts)
            dstName = tracePort(dstPorts(k), blockShortNames);
            if ~isempty(srcName) && ~isempty(dstName) && ~strcmp(srcName, dstName)
                connectionPairs(end+1,:) = sort({srcName, dstName}); %#ok<AGROW>
            end
        end
    end

    % 5) Deduplicate and build adjacency
    N = numel(blockShortNames);
    adjacencyMatrix = zeros(N);
    if ~isempty(connectionPairs)
        keys = cellfun(@(a,b) [a '->' b], connectionPairs(:,1), connectionPairs(:,2), ...
                       'UniformOutput', false);
        [~, ia] = unique(keys, 'stable');
        edges = connectionPairs(ia, :);

        idxMap = containers.Map(blockShortNames, 1:N);
        for e = 1:size(edges,1)
            i = idxMap(edges{e,1});
            j = idxMap(edges{e,2});
            adjacencyMatrix(i,j) = 1;
            adjacencyMatrix(j,i) = 1;
        end
    end

    % 6) (Optional) visualize
    G = graph(adjacencyMatrix, blockShortNames, 'upper');
    % Build subsystem map for coloring/grouping
    blockToSubsystem = containers.Map();
    for i = 1:N
        fullPath   = shortToFull(blockShortNames{i});
        parentPath = get_param(fullPath, 'Parent');
        [~, pName] = fileparts(parentPath);
        if strcmp(parentPath, modelName)
            blockToSubsystem(blockShortNames{i}) = '';
        else
            blockToSubsystem(blockShortNames{i}) = pName;
        end
    end
    G = G.addedge("TwoFluidHX2","Condenser2",1);
    G =G.addedge("TwoFluidHX2","Evap4",1);
    
    G =G.addedge("Junc","TwoFluidHX2",1);
    G =G.addedge("Split","TwoFluidHX2",1);

    G =G.addedge("Junc","Condenser",1);
    G =G.addedge("Pump","Separator",1);
    simulateSpringyGraph(G, blockShortNames, blockToSubsystem);
end


% -------------------------------------------------------------------------
function name = tracePort(startPort, blockShortNames)
    % BFS over port<->line, plus Goto/From and PMIOPort pass-through.

    visitedPorts = containers.Map('KeyType','double','ValueType','logical');
    visitedLines = containers.Map('KeyType','double','ValueType','logical');
    queue = {startPort};
    name  = '';

    while ~isempty(queue)
        port = queue{1}; queue(1) = [];

        % Skip invalid
        if port < 0, continue; end
        if isKey(visitedPorts, port), continue; end
        visitedPorts(port) = true;

        % Parent block of this port
        try
            blk = get_param(port, 'Parent');
        catch
            continue;
        end

        % Check if this block is one of our named components
        [~, s] = fileparts(blk);
        if ismember(s, blockShortNames)
            name = s;
            return;
        end

        % 1) Follow the attached line
        try
            line = get_param(port, 'Line');
        catch
            line = -1;
        end
        if line >= 0 && ~isKey(visitedLines, line)
            visitedLines(line) = true;
            % Enqueue the source port
            srcP = get_param(line, 'SrcPortHandle');
            queue{end+1} = srcP;
            % Enqueue every destination port
            dstP = get_param(line, 'DstPortHandle');
            for dp = dstP
                queue{end+1} = dp;
            end
        end

        % 2) Handle Goto/From (two-way)
        bType = get_param(blk, 'BlockType');
        if strcmp(bType, 'Goto')
            tag = get_param(blk, 'GotoTag');
            froms = find_system(bdroot(blk), 'BlockType','From','GotoTag',tag);
            for f = froms'
                lh = get_param(f{1}, 'LineHandles');
                if lh.Outport~=-1
                    dst = get_param(lh.Outport,'DstPortHandle');
                    queue{end+1} = dst(1);
                end
            end
        elseif strcmp(bType, 'From')
            tag = get_param(blk, 'GotoTag');
            gots = find_system(bdroot(blk), 'BlockType','Goto','GotoTag',tag);
            for g = gots'
                lh = get_param(g{1}, 'LineHandles');
                if lh.Inport~=-1
                    src = get_param(lh.Inport,'SrcPortHandle');
                    queue{end+1} = src;
                end
            end
        end

        % 3) Handle PMIOPort mask blocks
        if strcmp(get_param(blk,'MaskType'),'PMIOPort')
            lh = get_param(blk, 'LineHandles');
            if lh.Inport~=-1
                queue{end+1} = get_param(lh.Inport,'SrcPortHandle');
            end
            if lh.Outport~=-1
                queue{end+1} = get_param(lh.Outport,'DstPortHandle');
            end
        end
    end
end
