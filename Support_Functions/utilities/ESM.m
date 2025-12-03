classdef ESM < handle
    properties
        name
        dynamicsFunc
        state
        params
        input
        connections % Store connections as a struct with 'upstream' and 'downstream' fields
        components
        symData % Store symbolic data - symDataESM objects
        simData % store simulation data
        connectionTypeIn
        connectionTypeOut
        algOriginal   % symbolic vector of original (per-component) algebraic eqs
        algLinking    % symbolic vector of linking algebraic eqs
        algFuncName        % '<System>_alg_func'
        algLinkFuncName    % '<System>_link_alg_func'
    end

    methods
        function obj = ESM(name, dynamicsFunc, stateInit, stateUnits, ...
                params, inputUnits, upstream, connectionIn, ...
                downstream, connectionOut)
            if nargin == 0
                return; % allow empty construction
            end

            % ------------------------
            % 1) Handle missing args
            % ------------------------
            if nargin < 3, stateInit   = []; end
            if nargin < 4, stateUnits  = []; end
            if nargin < 5, params      = []; end
            if nargin < 6, inputUnits  = []; end
            if nargin < 7, upstream    = []; end
            if nargin < 8, connectionIn  = []; end
            if nargin < 9, downstream  = []; end
            if nargin < 10, connectionOut = []; end

            obj.name         = name;
            obj.dynamicsFunc = dynamicsFunc;
            obj.components   = {};

            % Connection-type metadata (these define number of ports)
            obj.connectionTypeIn  = connectionIn;
            obj.connectionTypeOut = connectionOut;

            % ------------------------
            % 2) Build symData via dynamicsFunc
            % ------------------------
            symDataObj  = symDataESM(name);
            obj.symData = symDataObj;

            nIn  = numel(connectionIn);
            nOut = numel(connectionOut);

            if nIn > 1 || nOut > 1
                obj.symData = obj.dynamicsFunc(obj.symData, nIn, nOut);
            else
                obj.symData = obj.dynamicsFunc(obj.symData);
            end

            % Now symData has sizes
            nState = double(obj.symData.state.size);
            nParam = double(obj.symData.parameter.size);
            nInput = double(obj.symData.input.size);

            % ------------------------
            % 3) Default / normalize stateInit, params
            % ------------------------
            if isempty(stateInit)
                stateInit = zeros(1, nState);
            end
            stateInit = reshape(stateInit, 1, []); % force row
            if numel(stateInit) ~= nState
                error('ESM:StateSizeMismatch', ...
                    'Expected %d state initial values, got %d.', ...
                    nState, numel(stateInit));
            end
            obj.state.init = stateInit;

            if isempty(params)
                params = zeros(1, nParam);
            end
            params = reshape(params, 1, []);
            if numel(params) ~= nParam
                error('ESM:ParamSizeMismatch', ...
                    'Expected %d parameters, got %d.', ...
                    nParam, numel(params));
            end
            obj.params = params;

            % ------------------------
            % 4) Default / normalize units
            % ------------------------
            % State units
            if isempty(stateUnits)
                stateUnits = strings(1, nState);
            else
                stateUnits = string(stateUnits(:)).';
                if numel(stateUnits) ~= nState
                    error('ESM:StateUnitsSizeMismatch', ...
                        'Expected %d state units, got %d.', ...
                        nState, numel(stateUnits));
                end
            end
            obj.state.units = stateUnits;

            % Input units
            if isempty(inputUnits)
                inputUnits = strings(1, nInput);
            else
                inputUnits = string(inputUnits(:)).';
                if numel(inputUnits) ~= nInput
                    error('ESM:InputUnitsSizeMismatch', ...
                        'Expected %d input units, got %d.', ...
                        nInput, numel(inputUnits));
                end
            end
            obj.input.units = inputUnits;

            % ------------------------
            % 5) Default / normalize connections
            % ------------------------
            nUpPorts   = numel(connectionIn);
            nDownPorts = numel(connectionOut);

            if isempty(upstream)
                upstream = strings(1, nUpPorts);
            else
                upstream = string(upstream(:)).';
                if numel(upstream) ~= nUpPorts
                    error('ESM:UpstreamSizeMismatch', ...
                        'Expected %d upstream entries, got %d.', ...
                        nUpPorts, numel(upstream));
                end
            end

            if isempty(downstream)
                downstream = strings(1, nDownPorts);
            else
                downstream = string(downstream(:)).';
                if numel(downstream) ~= nDownPorts
                    error('ESM:DownstreamSizeMismatch', ...
                        'Expected %d downstream entries, got %d.', ...
                        nDownPorts, numel(downstream));
                end
            end

            obj.connections = struct( ...
                'upstream',   upstream, ...
                'downstream', downstream);

            % ------------------------
            % 6) Finalize
            % ------------------------
            obj.symData.saveToFile();
            obj.Validate
        end



        function obj = addComponent(obj, component)
            obj.components{end + 1} = component;
        end

        function obj = concatenate(obj)
            obj.name = inputname(1);

            % Initialize system properties
            obj.state.init   = [];
            obj.state.units  = [];
            obj.params       = [];
            obj.input.units  = [];

            % Initialize storage for symDataESM objects
            obj.symData = [];  % Array to store component symDataESM objects

            n = length(obj.components); % Number of components

            % Collect symData
            for i = 1:n
                comp       = obj.components{i};
                obj.symData = [obj.symData, comp.symData];
            end

            % Concatenate numeric properties
            for i = 1:length(obj.components)
                comp = obj.components{i};
                obj.state.init  = [obj.state.init,  comp.state.init];
                obj.state.units = [obj.state.units, comp.state.units];
                obj.params      = [obj.params,      comp.params];
                obj.input.units = [obj.input.units, comp.input.units];
            end
        end

        function exportComponentFunctions(obj)
            outputDir = fullfile(pwd, 'temp');
            if ~exist(outputDir, 'dir')
                mkdir(outputDir);
            end

            for i = 1:length(obj.components)
                comp      = obj.components{i};
                obj.symData = comp.symData;

                if isempty(obj.symData.x_dot)
                    warning('Component "%s" has no x_dot. Skipping.', comp.name);
                    continue;
                end

                % Prepare symbolic variables
                x   = obj.symData.state.sym;
                u   = obj.symData.input.sym;
                p   = obj.symData.parameter.sym;
                ext = obj.symData.extern.sym;

                nvparam  = sym('params',  size(p));
                nvstates = sym('states',  size(x));
                nvextern = sym('extern',  size(ext));
                nvin     = sym('inputs',  size(u));

                xdot = obj.symData.x_dot;
                xdot = subs(xdot, p, nvparam);
                xdot = subs(xdot, x, nvstates);
                xdot = subs(xdot, ext, nvextern);
                xdot = subs(xdot, u, nvin);

                funcName = [char(comp.name) '_xdot_func'];
                filePath = fullfile(outputDir, funcName);
                matlabFunction(xdot, 'File', filePath, ...
                    'Vars', {nvparam, nvstates, nvextern, nvin, ...
                    obj.symData.upstream.sym, obj.symData.downstream.sym}, ...
                    'Optimize', false);
                fprintf('Exported %s.m\n', funcName);

                alg = obj.symData.x_dot;
                alg = subs(alg, p, nvparam);
                alg = subs(alg, x, nvstates);
                alg = subs(alg, ext, nvextern);
                alg = subs(alg, u, nvin);

                funcName = [char(comp.name) '_algVals_func'];
                filePath = fullfile(outputDir, funcName);
                matlabFunction(alg, 'File', filePath, ...
                    'Vars', {nvparam, nvstates, nvextern, nvin, ...
                    obj.symData.upstream.sym, obj.symData.downstream.sym}, ...
                    'Optimize', false);
                fprintf('Exported %s.m\n', funcName);
            end

            addpath(genpath(outputDir));
        end

        function obj = simplify(obj)
            n = length(obj.components); % Number of components

            % -----------------------------
            X = []; U = []; XDOT = []; PARAMS = [];
            EXTERN_syms = []; EXTERN_functions = []; EXTERN_inputs = []; EXTERN_flags = [];

            ALG_EQS_ORIG = sym([]);
            for ii = 1:n
                sd = obj.symData(ii);

                if ~isempty(sd.state.sym),     X       = [X, sd.state.sym];               end
                if ~isempty(sd.input.sym),     U       = [U, sd.input.sym];               end
                if ~isempty(sd.parameter.sym), PARAMS  = [PARAMS, sd.parameter.sym];      end
                if ~isempty(sd.x_dot),         XDOT    = [XDOT, sd.x_dot];                end

                if ~isempty(sd.extern.sym)
                    EXTERN_syms      = [EXTERN_syms,      sd.extern.sym];
                    EXTERN_functions = [EXTERN_functions, sd.extern.handle];
                    EXTERN_inputs    = [EXTERN_inputs,    sd.extern.funcIn];
                    EXTERN_flags     = [EXTERN_flags,     sd.extern.linFlag];
                end

                if ~isempty(sd.alg_eqs)
                    % store as equalities: sd.alg.sym == sd.alg_eqs
                    ALG_EQS_ORIG = [ALG_EQS_ORIG, sd.alg.sym == sd.alg_eqs]; %#ok<AGROW>
                end
            end

            % -----------------------------
            % 2) Build linking equalities
            % -----------------------------
            ALG_EQS_LINK = sym([]);  % linking constraints only
            for ii = 1:n
                cur = obj.components{ii};

                % Upstream links into current component
                for jj = 1:numel(cur.symData.upConnections)

                    if isempty(cur.symData.upConnections(jj).inputs) && ...
                            isempty(cur.symData.upConnections(jj).outputs) && ...
                            isempty(cur.symData.upConnections(jj).units)
                        continue;  % skip this one
                    end

                    upName = cur.connections.upstream(jj);
                    upIdx  = findComponentIndexByName(obj, upName);
                    upComp = obj.components{upIdx};
                    upPort = find(strcmp(upComp.connections.downstream, cur.name));

                    if ~isequal([cur.symData.upConnections(jj).units{:}], ...
                            [upComp.symData.downConnections(upPort).units{:}], ...
                            cur.connectionTypeIn(jj).requirements(:)')

                        error('check units , connection mismatch')
                        warning([cur.symData.upConnections(jj).units{:}])
                        warning([upComp.symData.downConnections(upPort).units{:}])
                        warning(cur.connectionTypeIn(jj).requirements(:)')
                    end

                    for kk = 1:numel(cur.symData.upConnections(jj).inputs)
                        if ~isempty(cur.symData.upConnections(jj).inputs(kk))
                            ALG_EQS_LINK = [ALG_EQS_LINK, ...
                                cur.symData.upConnections(jj).inputs{kk} == ...
                                upComp.symData.downConnections(upPort).outputs{kk}];
                        end
                    end
                end

                % Downstream links from current component
                for jj = 1:numel(cur.symData.downConnections)

                    if isempty(cur.symData.downConnections(jj).inputs) && ...
                            isempty(cur.symData.downConnections(jj).outputs) && ...
                            isempty(cur.symData.downConnections(jj).units)
                        continue;  % skip this one
                    end

                    dnName = cur.connections.downstream(jj);
                    dnIdx  = findComponentIndexByName(obj, dnName);
                    dnComp = obj.components{dnIdx};
                    dnPort = find(strcmp(dnComp.connections.upstream, cur.name));

                    if ~isequal([cur.symData.downConnections(jj).units{:}], ...
                            [dnComp.symData.upConnections(dnPort).units{:}], ...
                            cur.connectionTypeOut(jj).requirements(:)')

                        error('check units , connection mismatch')
                        warning([cur.symData.downConnections(jj).units{:}])
                        warning([dnComp.symData.upConnections(dnPort).units{:}])
                        warning(cur.connectionTypeOut(jj).requirements(:)')
                    end

                    for kk = 1:numel(cur.symData.downConnections(jj).inputs)
                        if ~isempty(cur.symData.downConnections(jj).inputs(kk))
                            ALG_EQS_LINK = [ALG_EQS_LINK, ...
                                cur.symData.downConnections(jj).inputs{kk} == ...
                                dnComp.symData.upConnections(dnPort).outputs{kk}];
                        end
                    end
                end
            end

            % Keep for debugging/inspection
            obj.algOriginal = ALG_EQS_ORIG;
            obj.algLinking  = ALG_EQS_LINK;

            ALG_EQS_TOTAL = [ALG_EQS_ORIG, ALG_EQS_LINK];

            % -----------------------------
            % 3) Substitute ALG_EQS_TOTAL into XDOT
            % -----------------------------
            left_eqs  = lhs(ALG_EQS_TOTAL);
            right_eqs = rhs(ALG_EQS_TOTAL);

            ALG_ORIG_SUB = rhs(ALG_EQS_ORIG);

            for i = 1:10
                XDOT        = subs(XDOT,        left_eqs, right_eqs);
                ALG_ORIG_SUB = subs(ALG_ORIG_SUB,left_eqs, right_eqs);
            end

            % Vectorize xdot (unchanged signature)
            nvparam  = sym('params', size(PARAMS));
            nvstates = sym('states', size(X));
            nvextern = sym('extern', size(EXTERN_syms));
            nvin     = sym('inputs', size(U));

            XDOT_vec = XDOT;
            XDOT_vec = subs(XDOT_vec, PARAMS,      nvparam);
            XDOT_vec = subs(XDOT_vec, X,           nvstates);
            XDOT_vec = subs(XDOT_vec, EXTERN_syms, nvextern);
            XDOT_vec = subs(XDOT_vec, U,           nvin);

            tstart = tic();

            outDir = fullfile(pwd,'temp');
            if ~exist(outDir,'dir'), mkdir(outDir); end

            matlabFunction(XDOT_vec, "File", fullfile(outDir, [char(obj.name) '_xdot_func']), ...
                "Vars", {nvparam, nvstates, nvextern, nvin}, "Optimize", false);
            addpath(genpath(outDir));
            obj.simData.nonlin.sizes = [length(nvparam), length(nvstates), ...
                length(nvextern), length(nvin)];

            % -----------------------------
            % 4) System-level algebraic function (original residuals)
            % -----------------------------
            RES_ORIG = ALG_ORIG_SUB;
            RES_ORIG = subs(RES_ORIG, PARAMS,      nvparam);
            RES_ORIG = subs(RES_ORIG, X,           nvstates);
            RES_ORIG = subs(RES_ORIG, EXTERN_syms, nvextern);
            RES_ORIG = subs(RES_ORIG, U,           nvin);

            obj.algFuncName = [char(obj.name) '_alg_func'];
            matlabFunction(RES_ORIG, "File", fullfile(outDir, obj.algFuncName), ...
                "Vars", {nvparam, nvstates, nvextern, nvin}, "Optimize", false);

            % -----------------------------
            % 5) External linearization + Jacobians (A,B)
            % -----------------------------
            extern_alg     = [];
            coeffSyms_list = [];
            numCoeff       = zeros(numel(EXTERN_functions),1);

            for ii = 1:numel(EXTERN_functions)
                if EXTERN_flags(ii) == "true"
                    extern_inputs_as_sym = sym(strsplit(EXTERN_inputs(ii)));
                    numCoeff(ii) = numel(extern_inputs_as_sym) + 1;
                    coeffSyms    = sym(strcat(string(EXTERN_syms(ii)),"_lin_data"), [1, numCoeff(ii)]);
                    right_side   = sum(coeffSyms(1:end-1) .* extern_inputs_as_sym) + coeffSyms(end);
                    extern_alg   = [extern_alg; EXTERN_syms(ii) == right_side]; %#ok<AGROW>
                    coeffSyms_list = [coeffSyms_list coeffSyms]; %#ok<AGROW>
                elseif EXTERN_flags(ii) ~= "false"
                    error("Invalid external function linearization flag");
                end
            end

            left_eqs_full  = lhs([ALG_EQS_TOTAL, extern_alg.']);
            right_eqs_full = rhs([ALG_EQS_TOTAL, extern_alg.']);

            XDOT_copy = XDOT;
            for i = 1:10
                XDOT_copy = subs(XDOT_copy, left_eqs_full, right_eqs_full);
            end

            XDOT_copy = subs(XDOT_copy, PARAMS, nvparam);
            extern_lin_coef = sym('extern_lin_coef', size(coeffSyms_list));
            XDOT_copy = subs(XDOT_copy, coeffSyms_list, extern_lin_coef);
            XDOT_copy = subs(XDOT_copy, X, nvstates);
            XDOT_copy = subs(XDOT_copy, EXTERN_syms, nvextern);
            XDOT_copy = subs(XDOT_copy, U, nvin);

            A = jacobian(XDOT_copy, nvstates);
            B = jacobian(XDOT_copy, nvin);

            matlabFunction(A, "File", fullfile(outDir, [char(obj.name) '_A_func']), ...
                "Vars", {nvparam, extern_lin_coef, nvstates, nvextern, nvin}, "Optimize", false);
            matlabFunction(B, "File", fullfile(outDir, [char(obj.name) '_B_func']), ...
                "Vars", {nvparam, extern_lin_coef, nvstates, nvextern, nvin}, "Optimize", false);

            toc(tstart);
            obj.simData.lin.sizes = [length(nvparam), length(extern_lin_coef), ...
                length(nvstates), length(nvextern), length(nvin)];

            % Map extern inputs to state indices
            indicies = cell(numel(EXTERN_functions), 1);
            for j = 1:numel(EXTERN_functions)
                extern_inputs_as_sym = sym(strsplit(EXTERN_inputs(j)));
                extern_inputs_as_sym = subs(extern_inputs_as_sym, left_eqs, right_eqs);
                extern_inputs_as_sym = subs(extern_inputs_as_sym, left_eqs, right_eqs);

                matching_indices = [];
                for k = 1:numel(extern_inputs_as_sym)
                    idx = find(X == extern_inputs_as_sym(k));
                    matching_indices = [matching_indices; idx(:)];
                end

                if ~isempty(matching_indices)
                    indicies{j} = matching_indices;
                else
                    indicies{j} = [];
                end
            end

            obj.simData.indicies = indicies;
            obj.simData.numCoeff = numCoeff;

            if ~isempty(EXTERN_functions)
                obj.simData.extern_functions = cellstr(EXTERN_functions);
            end
        end

        function Validate(obj)
            if obj.symData.state.size ~= numel(obj.state.init)
                sprintf("symData.state.size = %d", obj.symData.state.size);
                sprintf("length(obj.state.init) = %d", length(obj.state.init));
                error('Mismatch: Length of symData.state.size does not match length of state.init');
            end

            if obj.symData.parameter.size ~= numel(obj.params)
                sprintf("obj.symData.parameter.size = %d", obj.symData.parameter.size);
                sprintf("length(obj.params) = %d", length(obj.params));
                error('Mismatch: Number of parameters does not match across symData and params');
            end

            if obj.symData.input.size ~= numel(obj.input.units)
                sprintf("obj.symData.input.size = %d", obj.symData.input.size);
                sprintf("length(obj.input.units) = %d", length(obj.input.units));
                error('Mismatch: Number of input units does not match across symData and input.units');
            end
        end

        function plotConnections(obj)
            if isempty(obj.components)
                error("No components to plot.");
            end

            componentNames = cellfun(@(c) c.name, obj.components, 'UniformOutput', false);
            edges = [];

            % Build list of edges based on downstream connections
            for i = 1:length(obj.components)
                comp        = obj.components{i};
                downstreams = comp.connections.downstream;

                for j = 1:length(downstreams)
                    target = downstreams(j);
                    if any(strcmp(componentNames, target))
                        edges = [edges; {comp.name, target}];
                    else
                        warning("Component '%s' has downstream connection to unknown component '%s'.", ...
                            comp.name, target);
                    end
                end
            end

            if isempty(edges)
                error("No connections found.");
            end

            G = digraph(edges(:,1), edges(:,2));

            figure;
            plot(G, 'Layout', 'layered', ...
                'NodeLabel', G.Nodes.Name, ...
                'EdgeColor', [0.2 0.2 0.7], ...
                'ArrowSize', 15, ...
                'LineWidth', 1.5);
            title(sprintf("Component Connection Graph: %s", obj.name), 'FontWeight', 'bold');
        end




        function createESMSImulinkModel(obj, modelName)
            % createESMSImulinkModel  Create a Simulink model and wire ESM components.
            %
            %   modelName : char/string, e.g. 'p2p_4_comp'
            %   obj.components : cell array of ESM handles, e.g.
            %        {Pump, Split, Evap1, Evap2, Evap3, Junc, Condenser, Separator}

            comps = obj.components;

            if ~bdIsLoaded(modelName)
                new_system(modelName);
            else
                % Optional: clear existing contents but keep model
                obj.delete_contents(modelName);
            end
            open_system(modelName);

            % Map from component name -> ESM handle
            nameMap = containers.Map();
            for k = 1:numel(comps)
                comp = comps{k};
                nameMap(char(comp.name)) = comp;
            end

            % -----------------------------------------------------------------
            % 1) Generate per-component MATLAB functions and subsystems
            % -----------------------------------------------------------------
            for k = 1:numel(comps)
                comp = comps{k};
                individual_matlabfuncs(comp);        % your existing helper (outside class)
                createESMsimblock(modelName, comp);  % your existing function
            end

            % -----------------------------------------------------------------
            % 2) Wire two-way connections based on .connections fields
            % -----------------------------------------------------------------
            obj.connectESMBlocks(modelName, nameMap);
        end

        function readSimulinkConnections(obj, modelName)
            % updateESMConnectionsFromModel  Infer ESM.connections from a Simulink model.
            %
            %   modelName : Simulink model containing your ESM subsystems
            %   obj.components : cell array of ESM handle objects (Pump, Split, ...)

            if ~bdIsLoaded(modelName)
                load_system(modelName);
            end

            comps = obj.components;

            % Map name -> ESM
            nameMap = containers.Map();
            for k = 1:numel(comps)
                c = comps{k};
                nameMap(char(c.name)) = c;
            end

            % Set of valid ESM names (top-level subsystems we care about)
            esmNames = keys(nameMap);

            for k = 1:numel(comps)
                c        = comps{k};
                compName = char(c.name);
                blkPath  = [modelName '/' compName];

                if isempty(find_system(modelName,'SearchDepth',1,'Name',compName))
                    warning('Subsystem for "%s" not found in model "%s". Skipping.', ...
                        compName, modelName);
                    continue;
                end

                ports = get_param(blkPath, 'PortHandles');

                % Respect your object’s definition for number of ports
                nUp   = numel(c.connectionTypeIn);
                nDown = numel(c.connectionTypeOut);

                upNames   = strings(1, nUp);
                downNames = strings(1, nDown);

                % ---------------------- Upstream side (LConn) ----------------
                nLConn = numel(ports.LConn);
                for iUp = 1:nUp
                    if iUp > nLConn
                        upNames(iUp) = "";
                        continue;
                    end
                    ph    = ports.LConn(iUp);
                    neigh = obj.getOtherESMNameFromPort(ph, modelName, esmNames);
                    upNames(iUp) = string(neigh);
                end

                % -------------------- Downstream side (RConn) ----------------
                nRConn = numel(ports.RConn);
                for iDown = 1:nDown
                    if iDown > nRConn
                        downNames(iDown) = "";
                        continue;
                    end
                    ph    = ports.RConn(iDown);
                    neigh = obj.getOtherESMNameFromPort(ph, modelName, esmNames);
                    downNames(iDown) = string(neigh);
                end

                % Update component object in place (handle class)
                c.connections.upstream   = upNames;
                c.connections.downstream = downNames;
            end
        end

    end
    methods (Access = private)
        function connectESMBlocks(obj, modelName, nameMap)
            % Wire two-way physical connections using add_line and the
            % ESM.connections.(upstream/downstream) string arrays.

            comps = obj.components;

            % Avoid double-connecting the same pair
            connectedPairs = containers.Map('KeyType','char','ValueType','logical');

            for k = 1:numel(comps)
                srcObj  = comps{k};
                srcName = char(srcObj.name);          % ensure char
                blkSrc  = [modelName '/' srcName];

                portsSrc = get_param(blkSrc, 'PortHandles');

                % Convention: upstream ports = LConn, downstream = RConn
                nUp   = numel(srcObj.connectionTypeIn);
                nDown = numel(srcObj.connectionTypeOut);

                % Safety vs actual number of ports on the block
                nUp   = min(nUp,   numel(portsSrc.LConn));
                nDown = min(nDown, numel(portsSrc.RConn));

                % ------------------ Downstream connections -------------------
                for d = 1:nDown

                    % This may be string or char → normalize
                    tgtName = strtrim(srcObj.connections.downstream(d));
                    if tgtName == ""
                        continue;
                    end
                    tgtNameChar = char(tgtName);

                    if ~isKey(nameMap, tgtNameChar)
                        % Unknown / not in components
                        continue;
                    end

                    % Canonical key so we don't wire the same pair twice
                    pairKey = obj.makePairKey(srcName, tgtNameChar, d);
                    if isKey(connectedPairs, pairKey)
                        continue;
                    end

                    tgtObj   = nameMap(tgtNameChar);
                    blkTgt   = [modelName '/' tgtNameChar];
                    portsTgt = get_param(blkTgt, 'PortHandles');

                    % Find which upstream port on target points back to us
                    upIdx = find(strcmp(string(tgtObj.connections.upstream), string(srcName)), ...
                        1, 'first');
                    if isempty(upIdx)
                        warning('No upstream entry on "%s" for downstream "%s" -> "%s". Skipping.', ...
                            tgtNameChar, srcName, tgtNameChar);
                        continue;
                    end

                    % Bounds check vs actual LConn/RConn
                    if upIdx > numel(portsTgt.LConn)
                        warning('Target %s LConn has only %d ports, need %d.', ...
                            tgtNameChar, numel(portsTgt.LConn), upIdx);
                        continue;
                    end
                    if d > numel(portsSrc.RConn)
                        warning('Source %s RConn has only %d ports, need %d.', ...
                            srcName, numel(portsSrc.RConn), d);
                        continue;
                    end

                    srcPort = portsSrc.RConn(d);     % this component’s downstream port
                    tgtPort = portsTgt.LConn(upIdx); % target’s upstream port

                    % If either end already has a line, assume it's wired
                    try
                        srcLine = get_param(srcPort, 'Line');
                    catch
                        srcLine = -1;
                    end
                    try
                        tgtLine = get_param(tgtPort, 'Line');
                    catch
                        tgtLine = -1;
                    end
                    if srcLine ~= -1 || tgtLine ~= -1
                        connectedPairs(pairKey) = true;
                        continue;
                    end

                    % Old-school: add_line with port handles
                    add_line(modelName, srcPort, tgtPort, 'autorouting', 'on');

                    connectedPairs(pairKey) = true;
                end
            end
        end

        function key = makePairKey(~, a, b, dIdx)
            % MAKEPAIRKEY Create a canonical key for a connection pair.
            % a, b : component names (string or char, any order)
            % dIdx : downstream port index on source

            a = char(string(a));
            b = char(string(b));

            names = sort({a, b});  % cell array of char
            key   = sprintf('%s<->%s_d%d', names{1}, names{2}, dIdx);
        end

        function delete_contents(~, modelName)
            % Delete everything inside the model (optional helper).
            items = find_system(modelName, 'SearchDepth', 1, 'Type', 'Block');
            items = setdiff(items, modelName); % keep root
            for i = 1:numel(items)
                try
                    delete_block(items{i});
                catch
                end
            end
        end

        function otherName = getOtherESMNameFromPort(~, portHandle, modelName, esmNames)
            % Given a physical connection port handle (LConn or RConn) on an ESM
            % subsystem, follow the line and return the *other* ESM subsystem name.
            %
            % If unconnected or no other ESM found, returns "".

            otherName = "";

            % No line → unconnected port
            try
                lineH = get_param(portHandle, 'Line');
            catch
                return;
            end

            if lineH == -1
                return;
            end

            % Physical lines still have source + destination port handles.
            srcPort = get_param(lineH, 'SrcPortHandle');
            dstPort = get_param(lineH, 'DstPortHandle');   % may be vector

            allPorts = [srcPort(:); dstPort(:)];
            allPorts(allPorts == portHandle) = [];         % remove "self"

            if isempty(allPorts)
                return;
            end

            % In your networks, each port should connect to at most one other ESM
            for p = reshape(allPorts, 1, [])
                blk = get_param(p, 'Parent');             % e.g. 'modelName/Evap1' or deeper
                % Strip model name and get first path segment as the component name
                suffix = erase(blk, [modelName '/']);
                parts  = strsplit(suffix, '/');
                cand   = parts{1};

                if any(strcmp(esmNames, cand))
                    otherName = cand;
                    return;
                end
            end
        end
    end

    methods(Static)
        function buildFunctionWrapper()
            folderPath = strcat(pwd,'/Support_Functions/externalFunctions/');

            if ~isfolder(folderPath)
                error('The provided folder path is not valid.');
            end

            files = dir(fullfile(folderPath, '*.m'));
            if isempty(files)
                error('No MATLAB function files found in the folder.');
            end

            outputFile = fullfile(strcat(pwd,'/temp/'), 'externalFunctionWrapper.m');
            fid = fopen(outputFile, 'w');
            if fid == -1
                error('Could not create the output file.');
            end

            fprintf(fid, 'function out = externalFunctionWrapper(funcStr,inputs)\n');
            fprintf(fid, '%% Generated function to call all functions in the specified folder\n');

            functionNames = {files.name};

            fprintf(fid, '\n switch funcStr\n');
            for k = 1:length(functionNames)
                funcName = erase(functionNames{k}, '.m');
                fprintf(fid, strcat(' \n   case ''',funcName,''' \n'));
                fprintf(fid, '     out = %s(', funcName);
                num_inputs = nargin(str2func(funcName));
                for i = 1:num_inputs
                    if i == num_inputs
                        fprintf(fid, 'inputs{%d}', i);
                    else
                        fprintf(fid, 'inputs{%d},', i);
                    end
                end
                fprintf(fid, ');\n');
            end
            fprintf(fid, '\n   otherwise\n     out = -1;\n');
            fprintf(fid, ' end\n\n');
            fprintf(fid, 'end\n');
            fclose(fid);

            fprintf('Generated function saved as %s\n', outputFile);
        end
    end
end

function idx = findComponentIndexByName(subsystem, componentName)
% This function returns the index of the component in the subsystem based on its name.

% initialize the index as -1 (indicating not found)
idx = -1;

% Loop through the components and find the matching name
for i = 1:length(subsystem.components)
    if strcmp(subsystem.components{i}.name, componentName)
        idx = i;  % Set the index if a match is found
        break;  % Exit the loop once the component is found
    end
end
end