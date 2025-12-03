function createESMsimblock(modelName, ESMobj)
% createESMsimblock  Build a Simulink subsystem for a ESM object.

% -------------------------------------------------------------------------
% Flags based on symData
% -------------------------------------------------------------------------
numUpstream   = length(ESMobj.connectionTypeIn);
numDownstream = length(ESMobj.connectionTypeOut);
subsystemName = char(ESMobj.name);

hasExtern = ESMobj.symData.extern.size  > 0;
hasAlg    = ESMobj.symData.alg.size     > 0;
hasInput  = ESMobj.symData.input.size   > 0;
hasState  = ESMobj.symData.state.size   > 0;

% -------------------------------------------------------------------------
% Create / open model and subsystem
% -------------------------------------------------------------------------
if ~bdIsLoaded(modelName)
    new_system(modelName);
end
open_system(modelName);

subsys = [modelName '/' subsystemName];
if exist_block(subsys)
    delete_block(subsys);
end

val = getMaxYCoordinate(modelName);
if val < 0
    val = 100;
end

add_block('built-in/Subsystem', subsys, ...
    'Position', [145 val+20 455 val+160]);
open_system(subsys);

if hasInput
    add_block('built-in/Inport', [subsys '/u'], ...
        'Position', [-5 90 25 110]);
end

width_factor = 5;

% -------------------------------------------------------------------------
% Upstream Goto/From scaffolding
% -------------------------------------------------------------------------
for i = 1:numUpstream
    y = 90 + i * 60;
    fromPosition = [-5, y, 25, y + 20];
    gotoName  = ['to_up_'   num2str(i)];
    fromName  = ['from_up_' num2str(i)];

    add_block('built-in/Goto', [subsys '/' gotoName], ...
        'Position', [850, y+200, 850 + width_factor*20, y+220], ...
        'GotoTag', gotoName);

    add_block('built-in/From', [subsys '/' fromName], ...
        'Position', fromPosition + [0, 0, (width_factor-1)*20, 0], ...
        'GotoTag', fromName);
end

% -------------------------------------------------------------------------
% Downstream Goto/From scaffolding
% -------------------------------------------------------------------------
for i = 1:numDownstream
    y = 90 + (numUpstream + i) * 60;
    fromPosition = [-5, y, 25, y + 20];
    gotoName  = ['to_down_'   num2str(i)];
    fromName  = ['from_down_' num2str(i)];

    add_block('built-in/Goto', [subsys '/' gotoName], ...
        'Position', [850, y-200, 850 + width_factor*20, y-180], ...
        'GotoTag', gotoName);

    add_block('built-in/From', [subsys '/' fromName], ...
        'Position', fromPosition + [0, 0, (width_factor-1)*20, 0], ...
        'GotoTag', fromName);
end

% -------------------------------------------------------------------------
% Two-Way connections + PMIO Ports
% -------------------------------------------------------------------------
for i = 1:numUpstream
    gotoName = ['to_up_'   num2str(i)];
    fromName = ['from_up_' num2str(i)];
    y = 590 + i * 60;

    add_block('built-in/From', [subsys '/' gotoName '_1'], ...
        'Position', [-5, y, -5 + width_factor*20, y+20], ...
        'GotoTag', gotoName);

    add_block('built-in/Goto', [subsys '/' fromName '_1'], ...
        'Position', [395, y, 395 + width_factor*20, y+20], ...
        'GotoTag', fromName);

    add_block('built-in/TwoWayConnection', ...
        [subsys '/Two-Way Connection Upstream' num2str(i)], ...
        'Position', [150, y, 170, y+20]);

    add_block('built-in/PMIOPort', ...
        [subsys '/Upstream Port ' num2str(i)], ...
        'Position', [250, y, 280, y+30]);

    add_line(subsys, [gotoName '_1/1'], ...
                    ['Two-Way Connection Upstream' num2str(i) '/1']);
    add_line(subsys, ['Two-Way Connection Upstream' num2str(i) '/1'], ...
                    [fromName '_1/1']);
    add_line(subsys, ['Two-Way Connection Upstream' num2str(i) '/rconn 1'], ...
                    ['Upstream Port ' num2str(i) '/rconn 1']);
end

for i = 1:numDownstream
    gotoName = ['to_down_'   num2str(i)];
    fromName = ['from_down_' num2str(i)];
    y = 590 + i * 60;

    add_block('built-in/From', [subsys '/' gotoName '_1'], ...
        'Position', [520, y, 520 + width_factor*20, y+20], ...
        'GotoTag', gotoName);

    add_block('built-in/Goto', [subsys '/' fromName '_1'], ...
        'Position', [850, y, 850 + width_factor*20, y+20], ...
        'GotoTag', fromName);

    add_block('built-in/TwoWayConnection', ...
        [subsys '/Two-Way Connection Downstream' num2str(i)], ...
        'Position', [650, y, 670, y+20]);

    add_block('built-in/PMIOPort', ...
        [subsys '/Downstream Port ' num2str(i)], ...
        'Position', [750, y, 780, y+30]);
    set_param([subsys '/Downstream Port ' num2str(i)], 'Side', 'Right');

    add_line(subsys, [gotoName '_1/1'], ...
                    ['Two-Way Connection Downstream' num2str(i) '/1']);
    add_line(subsys, ['Two-Way Connection Downstream' num2str(i) '/1'], ...
                    [fromName '_1/1']);
    add_line(subsys, ['Two-Way Connection Downstream' num2str(i) '/rconn 1'], ...
                    ['Downstream Port ' num2str(i) '/rconn 1']);
end

% -------------------------------------------------------------------------
% Reduction blocks (only if idx nonempty)
% -------------------------------------------------------------------------
upstreamReducedNames = cell(1, numUpstream);
isUpActive           = false(1, numUpstream);
for i = 1:numUpstream
    y   = 90 + i * 60;
    pos = [60, y, 150, y+40];

    desiredIdx = find(~cellfun(@isempty, ESMobj.symData.upConnections(i).inputs));

    if isempty(desiredIdx)
        upstreamReducedNames{i} = '';
        continue;   % no reduce block, no use in other blocks
    end

    reduceScript = generateReduceScript(desiredIdx, 'upstream');
    blockName    = ['upstream_reduce' num2str(i)];

    add_matlab_function_block(modelName, subsys, blockName, pos, reduceScript);
    add_line(subsys, ['from_up_' num2str(i) '/1'], [blockName '/1']);

    upstreamReducedNames{i} = blockName;
    isUpActive(i)           = true;
end

downstreamReducedNames = cell(1, numDownstream);
isDownActive           = false(1, numDownstream);
for i = 1:numDownstream
    y   = 90 + (numUpstream + i) * 60;
    pos = [580, y, 670, y+40];

    desiredIdx = find(~cellfun(@isempty, ESMobj.symData.downConnections(i).inputs));

    if isempty(desiredIdx)
        downstreamReducedNames{i} = '';
        continue;
    end

    reduceScript = generateReduceScript(desiredIdx, 'downstream');
    blockName    = ['downstream_reduce' num2str(i)];

    add_matlab_function_block(modelName, subsys, blockName, pos, reduceScript);
    add_line(subsys, ['from_down_' num2str(i) '/1'], [blockName '/1']);

    downstreamReducedNames{i} = blockName;
    isDownActive(i)           = true;
end

activeUpIdx   = find(isUpActive);
activeDownIdx = find(isDownActive);
numUpActive   = numel(activeUpIdx);
numDownActive = numel(activeDownIdx);

% -------------------------------------------------------------------------
% Integrator + transpose (only if states exist)
% -------------------------------------------------------------------------
if hasState
    add_block('simulink/Continuous/Integrator', [subsys '/Integrator'], ...
        'Position', [460 265 495 305] + [0, 0, (width_factor-1)*10, 0], ...
        'InitialCondition', mat2str(ESMobj.state.init));

    add_block('simulink/Quick Insert/Math Operations/Transpose', ...
        [subsys '/x_transpose'], ...
        'Position', [520 265 555 305]);

    add_line(subsys, 'Integrator/1', 'x_transpose/1');
end

% -------------------------------------------------------------------------
% Logic blocks: external, x_dot, alg_vals, selectors
% -------------------------------------------------------------------------
if hasExtern
    externalScript = generateExternalScript(ESMobj, numUpActive, hasInput, hasState);
    add_matlab_function_block(modelName, subsys, 'external', ...
        [175 90 325 150] + [0, 0, (width_factor-1)*20, 0], ...
        externalScript);
end

if hasState
    xDotScript = generateXDotScript(ESMobj, numUpActive, numDownActive, hasExtern, hasInput);
    add_matlab_function_block(modelName, subsys, 'x_dot', ...
        [165 228 335 342] + [0, 0, (width_factor-1)*20, 0], ...
        xDotScript);
end

if hasAlg
    algValScript = generateAlgValsScript(ESMobj, numUpActive, numDownActive, hasExtern, hasInput, hasState);
    add_matlab_function_block(modelName, subsys, 'alg_vals', ...
        [165 360 335 470] + [0, 0, (width_factor-1)*20, 0], ...
        algValScript);
end

selectorAScript = generateSelectorAScript(ESMobj, numDownstream, hasState);
add_matlab_function_block(modelName, subsys, 'selectorA', ...
    [580 95 680 195] + [0, 0, (width_factor-1)*20, 0], ...
    selectorAScript.code);

selectorBScript = generateSelectorBScript(ESMobj, numUpstream, hasState);
add_matlab_function_block(modelName, subsys, 'selectorB', ...
    [580 295 680 395] + [0, 0, (width_factor-1)*20, 0], ...
    selectorBScript.code);

% -------------------------------------------------------------------------
% Wiring: external inputs
% -------------------------------------------------------------------------
if hasExtern
    port = 1;

    if hasInput
        add_line(subsys, 'u/1', ['external/' num2str(port)]);
        port = port + 1;
    end

    % use only active upstream ports
    for k = 1:numUpActive
        i = activeUpIdx(k);
        add_line(subsys, [upstreamReducedNames{i} '/1'], ...
                        ['external/' num2str(port)]);
        port = port + 1;
    end

    if hasState
        add_line(subsys, 'x_transpose/1', ['external/' num2str(port)]);
    end
end

% -------------------------------------------------------------------------
% Wiring: selectorA
% -------------------------------------------------------------------------
portNum = 1;

if hasState
    add_line(subsys, 'x_transpose/1', ['selectorA/' num2str(portNum)]);
    portNum = portNum + 1;
end

if hasExtern && selectorAScript.usesExtern && numDownstream > 0
    add_line(subsys, 'external/1', ['selectorA/' num2str(portNum)]);
    portNum = portNum + 1;
end

if hasAlg && selectorAScript.usesAlg && numDownstream > 0
    add_line(subsys, 'alg_vals/1', ['selectorA/' num2str(portNum)]);
    portNum = portNum + 1;
end

for i = 1:numDownstream
    add_line(subsys, ['selectorA/' num2str(i)], ...
                    ['to_down_' num2str(i) '/1']);
end

% -------------------------------------------------------------------------
% Wiring: selectorB
% -------------------------------------------------------------------------
portNum = 1;

if hasState
    add_line(subsys, 'x_transpose/1', ['selectorB/' num2str(portNum)]);
    portNum = portNum + 1;
end

if hasExtern && selectorBScript.usesExtern && numUpstream > 0
    add_line(subsys, 'external/1', ['selectorB/' num2str(portNum)]);
    portNum = portNum + 1;
end

if hasAlg && selectorBScript.usesAlg && numUpstream > 0
    add_line(subsys, 'alg_vals/1', ['selectorB/' num2str(portNum)]);
    portNum = portNum + 1;
end

for i = 1:numUpstream
    add_line(subsys, ['selectorB/' num2str(i)], ...
                    ['to_up_' num2str(i) '/1']);
end

% -------------------------------------------------------------------------
% Wiring: x_dot (only if states exist)
% -------------------------------------------------------------------------
if hasState
    port = 1;

    if hasInput
        add_line(subsys, 'u/1', ['x_dot/' num2str(port)]);
        port = port + 1;
    end

    % active upstream reduced signals
    for k = 1:numUpActive
        i = activeUpIdx(k);
        add_line(subsys, [upstreamReducedNames{i} '/1'], ...
                        ['x_dot/' num2str(port)]);
        port = port + 1;
    end

    % active downstream reduced signals
    for k = 1:numDownActive
        i = activeDownIdx(k);
        add_line(subsys, [downstreamReducedNames{i} '/1'], ...
                        ['x_dot/' num2str(port)]);
        port = port + 1;
    end

    add_line(subsys, 'x_transpose/1', ['x_dot/' num2str(port)]);
    port = port + 1;

    if hasExtern
        add_line(subsys, 'external/1', ['x_dot/' num2str(port)]);
    end

    add_line(subsys, 'x_dot/1', 'Integrator/1');
end

% -------------------------------------------------------------------------
% Wiring: alg_vals (only if exists)
% -------------------------------------------------------------------------
if hasAlg
    port = 1;

    if hasInput
        add_line(subsys, 'u/1', ['alg_vals/' num2str(port)]);
        port = port + 1;
    end

    for k = 1:numUpActive
        i = activeUpIdx(k);
        add_line(subsys, [upstreamReducedNames{i} '/1'], ...
                        ['alg_vals/' num2str(port)]);
        port = port + 1;
    end

    for k = 1:numDownActive
        i = activeDownIdx(k);
        add_line(subsys, [downstreamReducedNames{i} '/1'], ...
                        ['alg_vals/' num2str(port)]);
        port = port + 1;
    end

    if hasState
        add_line(subsys, 'x_transpose/1', ['alg_vals/' num2str(port)]);
        port = port + 1;
    end

    if hasExtern
        add_line(subsys, 'external/1', ['alg_vals/' num2str(port)]);
    end
end

% -------------------------------------------------------------------------
% Mask parameters
% -------------------------------------------------------------------------
maskObj = Simulink.Mask.create(subsys);
maskObj.addParameter('Name', 'ESM_object', 'Type', 'edit', ...
    'Prompt', 'ESM object from matlab workspace (e.g. pump)', ...
    'Value', char(ESMobj.name));
maskObj.getParameter('ESM_object').ReadOnly = 'on';

inputTypes  = strjoin(arrayfun(@(i) char(ESMobj.connectionTypeIn(i).type_name), ...
                     1:numUpstream, 'UniformOutput', false), ', ');
outputTypes = strjoin(arrayfun(@(i) char(ESMobj.connectionTypeOut(i).type_name), ...
                     1:numDownstream, 'UniformOutput', false), ', ');

maskObj.addParameter('Name', 'upstreamConnectionType', 'Type', 'edit', ...
    'Prompt', 'Upstream connection types', 'Value', inputTypes);
maskObj.addParameter('Name', 'downstreamConnectionType', 'Type', 'edit', ...
    'Prompt', 'Downstream connection types', 'Value', outputTypes);
maskObj.getParameter('upstreamConnectionType').ReadOnly   = 'on';
maskObj.getParameter('downstreamConnectionType').ReadOnly = 'on';

end % createESMsimblock

% =========================================================================
% Helper: add MATLAB Function block and inject script
% =========================================================================
function add_matlab_function_block(modelName, parent, name, position, script)
fullPath = [parent '/' name];
if exist_block(fullPath)
    delete_block(fullPath);
end

add_block('simulink/User-Defined Functions/MATLAB Function', fullPath, ...
    'Position', position);

rt    = sfroot;
model = rt.find('-isa', 'Simulink.BlockDiagram', 'Name', modelName);
blk   = model.find('-isa', 'Stateflow.EMChart', 'Path', fullPath);
blk.Script = script;
end

% =========================================================================
% Helper: does block exist?
% =========================================================================
function tf = exist_block(blockPath)
try
    get_param(blockPath, 'BlockType');
    tf = true;
catch
    tf = false;
end
end

% =========================================================================
% Helper: max Y coordinate in a model
% =========================================================================
function maxY = getMaxYCoordinate(modelName)
if ~bdIsLoaded(modelName)
    load_system(modelName);
end

blocks = find_system(modelName, 'Type', 'Block');
maxY   = -inf;

for i = 1:length(blocks)
    try
        pos  = get_param(blocks{i}, 'Position');
        maxY = max(maxY, pos(4));  % bottom edge
    catch
    end
end

if ~isfinite(maxY)
    maxY = 100;  % Default fallback
end

fprintf('Maximum Y coordinate (bottom edge): %d\n', maxY);
end

% =========================================================================
% Script generators
% =========================================================================
function script = generateXDotScript(ESMobj, numUpActive, numDownActive, hasExtern, hasInput)
% Generate x_dot MATLAB Function script with fixed 6-arg call into *_xdot_func
% Call pattern:
%   tmp = name_xdot_func(params, x_or_[], extern_or_[], u_or_[], upstream_bus, downstream_bus);

funcName = [char(ESMobj.name) '_xdot_func'];
paramStr = mat2str(ESMobj.params(:).');     % row vector
nStates  = max(1, numel(ESMobj.state.init));

% Names for upstream / downstream inputs (active only)
upNames   = arrayfun(@(i) sprintf('upstream_in%d', i), 1:numUpActive,   'UniformOutput', false);
downNames = arrayfun(@(i) sprintf('downstream_in%d', i), 1:numDownActive, 'UniformOutput', false);

% fcn argument list:
% x_dot = fcn([u?], upstream*, downstream*, x, [external_vals?])
argList = {};

if hasInput
    argList{end+1} = 'u';
end

argList = [argList, upNames, downNames];
argList{end+1} = 'x';  % hasState is assumed true when this is called

if hasExtern
    argList{end+1} = 'external_vals';
end

header = sprintf('function x_dot = fcn(%s)', strjoin(argList, ', '));

% Build upstream_bus and downstream_bus strings
if numUpActive == 0
    upBusStr = '[]';
elseif numUpActive == 1
    upBusStr = upNames{1};
else
    upBusStr = ['[' strjoin(upNames, ', ') ']'];
end

if numDownActive == 0
    downBusStr = '[]';
elseif numDownActive == 1
    downBusStr = downNames{1};
else
    downBusStr = ['[' strjoin(downNames, ', ') ']'];
end

% 6-argument call into *_xdot_func:
%   (params, x, extern, u, upstream_bus, downstream_bus)
Nreq         = 6;
callArgsCell = cell(1, Nreq);

callArgsCell{1} = paramStr;          % params
callArgsCell{2} = 'transpose(x)';    % x

if hasExtern
    callArgsCell{3} = 'external_vals';
else
    callArgsCell{3} = '[]';
end

if hasInput
    callArgsCell{4} = 'u';
else
    callArgsCell{4} = '[]';
end

callArgsCell{5} = upBusStr;
callArgsCell{6} = downBusStr;

callArgs = strjoin(callArgsCell, ', ');
callLine = sprintf('tmp = %s(%s);', funcName, callArgs);

body = {
    '%% Preallocate for Simulink sizing (force non-empty)'
    sprintf('x_dot = zeros(1, %d);', nStates)
    callLine
    'if ~isempty(tmp)'
    '    x_dot = tmp;'
    'end'
    };

scriptLines = [{header}; body];
script      = strjoin(scriptLines, sprintf('\n'));
end

% -------------------------------------------------------------------------
function script = generateAlgValsScript(ESMobj, numUpActive, numDownActive, hasExtern, hasInput, hasState)
% Generate alg_vals MATLAB Function script with fixed 6-arg call into *_algVals_func
% Call pattern:
%   tmp = name_algVals_func(params, x_or_[], extern_or_[], u_or_[], upstream_bus, downstream_bus);

funcName = [char(ESMobj.name) '_algVals_func'];
paramStr = mat2str(ESMobj.params(:).');     % row vector
numAlg   = ESMobj.symData.alg.size;
outLen   = max(1, numAlg);

upNames   = arrayfun(@(i) sprintf('upstream_in%d', i), 1:numUpActive,   'UniformOutput', false);
downNames = arrayfun(@(i) sprintf('downstream_in%d', i), 1:numDownActive, 'UniformOutput', false);

% fcn argument list:
% algVals = fcn([u?], upstream*, downstream*, [x?], [external_vals?])
argList = {};

if hasInput
    argList{end+1} = 'u';
end

argList = [argList, upNames, downNames];

if hasState
    argList{end+1} = 'x';
end

if hasExtern
    argList{end+1} = 'external_vals';
end

header = sprintf('function algVals = fcn(%s)', strjoin(argList, ', '));

% upstream_bus
if numUpActive == 0
    upBusStr = '[]';
elseif numUpActive == 1
    upBusStr = upNames{1};
else
    upBusStr = ['[' strjoin(upNames, ', ') ']'];
end

% downstream_bus
if numDownActive == 0
    downBusStr = '[]';
elseif numDownActive == 1
    downBusStr = downNames{1};
else
    downBusStr = ['[' strjoin(downNames, ', ') ']'];
end

% 6-argument call: (params, x_or_[], extern_or_[], u_or_[], upstream_bus, downstream_bus)
Nreq         = 6;
callArgsCell = cell(1, Nreq);

callArgsCell{1} = paramStr;

if hasState
    callArgsCell{2} = 'transpose(x)';
else
    callArgsCell{2} = '[]';
end

if hasExtern
    callArgsCell{3} = 'external_vals';
else
    callArgsCell{3} = '[]';
end

if hasInput
    callArgsCell{4} = 'u';
else
    callArgsCell{4} = '[]';
end

callArgsCell{5} = upBusStr;
callArgsCell{6} = downBusStr;

callArgs = strjoin(callArgsCell, ', ');
callLine = sprintf('tmp = %s(%s);', funcName, callArgs);

body = {
    '%% Preallocate for Simulink sizing (force non-empty)'
    sprintf('algVals = zeros(1, %d);', outLen)
    callLine
    'if ~isempty(tmp)'
    '    algVals = tmp;'
    'end'
    };

scriptLines = [{header}; body];
script      = strjoin(scriptLines, sprintf('\n'));
end

function script = generateExternalScript(ESMobj, numUpActive, hasInput, hasState)
% Generate external_vals MATLAB Function script

n           = ESMobj.symData.extern.size;
funcHandles = ESMobj.symData.extern.handle;
funcInputs  = ESMobj.symData.extern.funcIn;

upNames = arrayfun(@(k) sprintf('upstream_in%d', k), 1:numUpActive, ...
                   'UniformOutput', false);

% -------------------------------------------------------------------------
% Build function header: external_vals = fcn([u?], upstream*, [x?])
% -------------------------------------------------------------------------
argList = {};
if hasInput
    argList{end+1} = 'u';
end

argList = [argList, upNames];

if hasState
    argList{end+1} = 'x';
end

header = sprintf('function external_vals = fcn(%s)', strjoin(argList, ', '));

% -------------------------------------------------------------------------
% Body lines
% -------------------------------------------------------------------------
lines = {};

if hasState
    lines{end+1} = 'x = reshape(x, 1, []);';
end

outLen = max(1, n);
lines{end+1} = sprintf('external_vals = zeros(1, %d);', outLen);

nameChar = char(ESMobj.name);

for i = 1:n
    tokens    = strsplit(funcInputs{i});
    argTokens = cell(1, numel(tokens));
    for j = 1:numel(tokens)
        token = tokens{j};
        if contains(token, 'upstream')
            % token like '<name>_upstreamk' → index k into upstream_in1
            idx = sscanf(token, [nameChar '_upstream%d']);
            argTokens{j} = sprintf('upstream_in1(%d)', idx);
        else
            % treat as state index: '<name>_statek'
            if ~hasState
                error('External function requires states but hasState == false.');
            end
            idx = sscanf(token, [nameChar '_state%d']);
            argTokens{j} = sprintf('x(%d)', idx);
        end
    end
    lines{end+1} = sprintf( ...
        'external_vals(%d) = externalFunctionWrapper("%s", {%s});', ...
        i, funcHandles{i}, strjoin(argTokens, ', ') );
end

% -------------------------------------------------------------------------
% Flatten to column before vertical concatenation
% -------------------------------------------------------------------------
scriptLines = [{header}; lines(:)];
script      = strjoin(scriptLines, sprintf('\n'));
end

function script = generateSelectorAScript(ESMobj, numDownstream, hasState)
% Generate MATLAB Function code for SelectorA (downstream connections)

stateSyms  = ESMobj.symData.state.sym;
externSyms = ESMobj.symData.extern.sym;
paramSyms  = ESMobj.symData.parameter.sym;
algSyms    = ESMobj.symData.alg.sym;

% Cell array of symbol vectors, one per downstream port
connSyms = {ESMobj.symData.downConnections(1:numDownstream).outputs}.';

outputs    = cell(1, numDownstream);
body       = {};   % cell array of code lines
usesExtern = false;
usesAlg    = false;

for i = 1:numDownstream
    syms_i  = connSyms{i};
    n_i     = numel(syms_i);
    entries = cell(1, n_i);

    for j = 1:n_i
        s = syms_i(j);
        if hasState && any(s == stateSyms)
            idx        = find(s == stateSyms, 1);
            entries{j} = sprintf('x(%d)', idx);
        elseif any(s == externSyms)
            usesExtern = true;
            idx        = find(s == externSyms, 1);
            entries{j} = sprintf('external_vals(%d)', idx);
        elseif any(s == paramSyms)
            idx        = find(s == paramSyms, 1);
            entries{j} = mat2str(ESMobj.params(idx));
        elseif any(s == algSyms)
            usesAlg    = true;
            idx        = find(s == algSyms, 1);
            entries{j} = sprintf('alg_vals(%d)', idx);
        elseif isempty(s{:})
            warning('SelectorA: empty symbol slot encountered');
            entries{j} = '0';
        else
            error('SelectorA: Symbol "%s" not found.', char(s));
        end
    end

    outputs{i}  = sprintf('to_downstream%d', i);

    % Fixed-size preallocation
    body{end+1} = sprintf('%s = zeros(1, %d);', outputs{i}, n_i);

    % Element-wise assignments to avoid dynamic concatenation
    for j = 1:n_i
        body{end+1} = sprintf('%s(%d) = %s;', outputs{i}, j, entries{j});
    end
end

% Build argument list
argList = {};
if hasState
    argList{end+1} = 'x';
end
if usesExtern
    argList{end+1} = 'external_vals';
end
if usesAlg
    argList{end+1} = 'alg_vals';
end

header = sprintf('function [%s] = fcn(%s)', ...
    strjoin(outputs, ', '), ...
    strjoin(argList, ', '));

% Reshape lines
reshapeLines = {};
if hasState
    reshapeLines{end+1} = 'x = reshape(x, 1, []);';
end
if usesExtern
    reshapeLines{end+1} = 'external_vals = reshape(external_vals, 1, []);';
end
if usesAlg
    reshapeLines{end+1} = 'alg_vals = reshape(alg_vals, 1, []);';
end

% Flatten to columns before vertical concatenation
scriptLines = [ {header}; reshapeLines(:); body(:) ];
scriptCode  = strjoin(scriptLines, sprintf('\n'));

script = struct('code',       scriptCode, ...
                'usesExtern', usesExtern, ...
                'usesAlg',    usesAlg);
end


function script = generateSelectorBScript(ESMobj, numUpstream, hasState)
% Generate MATLAB Function code for SelectorB (upstream connections)

stateSyms  = ESMobj.symData.state.sym;
externSyms = ESMobj.symData.extern.sym;
paramSyms  = ESMobj.symData.parameter.sym;
algSyms    = ESMobj.symData.alg.sym;

% Cell array of symbol vectors, one per upstream port
connSyms = {ESMobj.symData.upConnections(1:numUpstream).outputs}.';

outputs    = cell(1, numUpstream);
body       = {};   % cell array of code lines
usesExtern = false;
usesAlg    = false;

for i = 1:numUpstream
    syms_i  = connSyms{i};
    n_i     = numel(syms_i);
    entries = cell(1, n_i);

    for j = 1:n_i
        s = syms_i(j);
        if hasState && any(s == stateSyms)
            idx        = find(s == stateSyms, 1);
            entries{j} = sprintf('x(%d)', idx);
        elseif any(s == externSyms)
            usesExtern = true;
            idx        = find(s == externSyms, 1);
            entries{j} = sprintf('external_vals(%d)', idx);
        elseif any(s == paramSyms)
            idx        = find(s == paramSyms, 1);
            entries{j} = mat2str(ESMobj.params(idx));
        elseif any(s == algSyms)
            usesAlg    = true;
            idx        = find(s == algSyms, 1);
            entries{j} = sprintf('alg_vals(%d)', idx);
        elseif isempty(s{:})
            warning('SelectorB: empty symbol slot encountered');
            entries{j} = '0';
        else
            error('SelectorB: Symbol "%s" not found.', char(s));
        end
    end

    outputs{i}  = sprintf('to_upstream%d', i);

    % Fixed-size preallocation
    body{end+1} = sprintf('%s = zeros(1, %d);', outputs{i}, n_i);

    % Element-wise assignments to avoid dynamic concatenation
    for j = 1:n_i
        body{end+1} = sprintf('%s(%d) = %s;', outputs{i}, j, entries{j});
    end
end

% Build argument list
argList = {};
if hasState
    argList{end+1} = 'x';
end
if usesExtern
    argList{end+1} = 'external_vals';
end
if usesAlg
    argList{end+1} = 'alg_vals';
end

header = sprintf('function [%s] = fcn(%s)', ...
    strjoin(outputs, ', '), ...
    strjoin(argList, ', '));

% Reshape lines
reshapeLines = {};
if hasState
    reshapeLines{end+1} = 'x = reshape(x, 1, []);';
end
if usesExtern
    reshapeLines{end+1} = 'external_vals = reshape(external_vals, 1, []);';
end
if usesAlg
    reshapeLines{end+1} = 'alg_vals = reshape(alg_vals, 1, []);';
end

% Flatten to columns before vertical concatenation
scriptLines = [ {header}; reshapeLines(:); body(:) ];
scriptCode  = strjoin(scriptLines, sprintf('\n'));

script = struct('code',       scriptCode, ...
                'usesExtern', usesExtern, ...
                'usesAlg',    usesAlg);
end



% -------------------------------------------------------------------------
function script = generateReduceScript(idx, blockName)
% Generate reduction MATLAB Function script for a subset of indices
inputVar  = [blockName '_in1'];
outputVar = [blockName '_reduced1'];

n      = numel(idx);
idxStr = sprintf('%d ', idx);  % e.g. "2 " or "2 4 5 "

scriptLines = {
    sprintf('function %s = fcn(%s)', outputVar, inputVar)
    sprintf('%s = zeros(1,%d,''like'',%s);', outputVar, n, inputVar)
    sprintf('%s(1:%d) = %s([%s]);', outputVar, n, inputVar, idxStr)
    };

script = strjoin(scriptLines, sprintf('\n'));
end
