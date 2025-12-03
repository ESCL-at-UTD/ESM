classdef FluidProperties < handle
    properties
        FluidName               % CoolProp fluid string
        InputMode               % 'PH' or 'PT'
        Pressure                % Pressure grid [Pa]
        Xgrid                   % H grid [J/kg] if PH; T grid [K] if PT
        Enthalpy                % Always populated
        Temperature             % Always populated
        Props struct            % Struct of property grids: Props.<key> same size as Pressure
        SmoothedDensity
        SmoothIter = 0          % Number of smoothing passes (constructor-set)
        SaturationLines         % PH: [h_vap; h_liq; p],  PT: [T_sat; NaN; p]
        SaturationNNLiquid
        SaturationNNVapor
        ModelNets struct        % Optional trained NNs per property
    end

    methods
        function obj = FluidProperties(fluid, mode, P_range, X_range, propKeys, smoothIter)
            % FluidProperties(fluid, mode, P_range, X_range, propKeys, smoothIter)
            % mode: 'PH' (P-H) or 'PT' (P-T)
            % smoothIter: integer >= 0; if >0, smooth all grids after generation

            if nargin < 1 || isempty(fluid), error('Fluid name must be specified.'); end
            obj.FluidName = fluid;

            if nargin < 2 || isempty(mode), mode = 'PH'; end
            mode = upper(string(mode));
            if ~ismember(mode, ["PH","PT"]), error('mode must be ''PH'' or ''PT''.'); end
            obj.InputMode = char(mode);

            if nargin < 6 || isempty(smoothIter), smoothIter = 0; end
            validateattributes(smoothIter, {'numeric'}, {'scalar','integer','nonnegative'});
            obj.SmoothIter = smoothIter;

            % Defaults
            default_size = 100;
            if nargin < 3 || isempty(P_range)
                P_range = obj.defaultPressureRange(default_size);
            end
            if nargin < 4 || isempty(X_range)
                if mode == "PH"
                    X_range = obj.defaultEnthalpyRange(P_range, default_size);
                else
                    X_range = obj.defaultTemperatureRange(P_range, default_size);
                end
            end
            if nargin < 5 || isempty(propKeys)
                propKeys = {'T','D'};     % minimal default
            end
            propKeys = obj.normalizeKeys(propKeys); % handle aliases like 'Cp'→'Cpmass'

            % Mesh
            [P, X] = meshgrid(P_range, X_range);
            obj.Pressure = P;  obj.Xgrid = X;

            % Populate base H,T regardless of mode
            switch obj.InputMode
                case 'PH'
                    obj.Enthalpy    = X;
                    obj.Temperature = obj.gridProps('T', 'P', P, 'H', X);
                case 'PT'
                    obj.Temperature = X;
                    obj.Enthalpy    = obj.gridProps('H', 'P', P, 'T', X);
            end
            obj.Temperature = inpaint_nans(obj.Temperature, 1);
            obj.Enthalpy    = inpaint_nans(obj.Enthalpy, 1);

            % Generic properties
            obj.Props = struct();
            obj.ModelNets = struct();

            for k = 1:numel(propKeys)
                key = propKeys{k};
                if obj.InputMode == "PH"
                    G = obj.gridProps(key, 'P', P, 'H', X);
                else
                    G = obj.gridProps(key, 'P', P, 'T', X);
                end
                obj.Props.(key) = inpaint_nans(G, 1);
            end

            % Optional smoothing for ALL grids (Temperature, Enthalpy, and Props)
            if obj.SmoothIter > 0

                propNames = fieldnames(obj.Props);
                for ii = 1:numel(propNames)
                    key = propNames{ii};
                    obj.Props.(key) = obj.smoothGrid(obj.Props.(key), obj.SmoothIter);
                end
            end

            % Density convenience mirror
            if isfield(obj.Props, 'D')
                obj.SmoothedDensity = obj.Props.D;  % mirrors current stored density (smoothed if SmoothIter>0)
            else
                obj.SmoothedDensity = [];
            end

            % Saturation curves
            obj.SaturationLines = obj.generateSaturationLines();
        end

        function generateNNCode(obj, key, filename)
            % generateNNCode  Emit a MATLAB function that evaluates a trained NN
            % and its partial derivatives.
            %
            % Inputs:
            %   key      : property key used for training (e.g., 'Cpmass','D','T','Cp')
            %   filename : base filename (without .m). If empty, one is generated.
            %
            % Output file signature:
            %   function [y, dy_dp, dy_dx] = <filename>(p, x)
            %     where x = H (if PH mode) or T (if PT mode)

            key = obj.normalizeKeys({key}); key = key{1};
            if ~isfield(obj.ModelNets, key) || isempty(obj.ModelNets.(key))
                error('No trained network found for key "%s". Train it first.', key);
            end
            net = obj.ModelNets.(key);

            W1 = net.IW{1};
            b1 = net.b{1};
            W2 = net.LW{2,1};
            b2 = net.b{2};

            in_ps  = net.inputs{1}.processSettings{1};
            out_ps = net.outputs{2}.processSettings{1};

            if nargin < 3 || isempty(filename)
                filename = sprintf('%s_%s_%s_net', obj.FluidName, key, obj.InputMode);
            end
            funcName = filename;

            outputDir = pwd;
            outputFile = fullfile(outputDir, strcat('\', funcName, '.m'));
            fid = fopen(outputFile, 'w');
            if fid == -1, error('Could not open file for writing: %s', outputFile); end

            if strcmp(obj.InputMode,'PH')
                xLabel = 'H (J/kg)';
            else
                xLabel = 'T (K)';
            end

            fprintf(fid, 'function [y, dy_dp, dy_dx] = %s(p, x)\n', funcName);
            fprintf(fid, '%% Auto-generated NN for %s (%s mode). x = %s\n', key, obj.InputMode, xLabel);
            fprintf(fid, '%% Inputs can be scalars or vectors of equal length.\n\n');

            fprintf(fid, 'W1 = %s;\n', mat2str(W1));
            fprintf(fid, 'b1 = %s;\n', mat2str(b1));
            fprintf(fid, 'W2 = %s;\n', mat2str(W2));
            fprintf(fid, 'b2 = %s;\n\n', mat2str(b2));

            fprintf(fid, 'in_xoffset = %s;  in_gain = %s;  in_ymin = %s;\n', ...
                mat2str(in_ps.xoffset), mat2str(in_ps.gain), mat2str(in_ps.ymin));
            fprintf(fid, 'out_xoffset = %s; out_gain = %s; out_ymin = %s;\n\n', ...
                mat2str(out_ps.xoffset), mat2str(out_ps.gain), mat2str(out_ps.ymin));

            fprintf(fid, 'x = x(:); p = p(:);\n');
            fprintf(fid, 'N = numel(x);\n');
            fprintf(fid, 'y = zeros(N,1); dy_dp = zeros(N,1); dy_dx = zeros(N,1);\n\n');

            fprintf(fid, 'for i = 1:N\n');
            fprintf(fid, '    u = [x(i); p(i)];\n');
            fprintf(fid, '    u_n = (u - in_xoffset) .* in_gain + in_ymin;\n');
            fprintf(fid, '    n1 = W1*u_n + b1;\n');
            fprintf(fid, '    a1 = 2./(1+exp(-2*n1)) - 1;  %% tansig\n');
            fprintf(fid, '    out = W2*a1 + b2;            %% linear output\n');
            fprintf(fid, '    y_lin = (out - out_ymin) ./ out_gain + out_xoffset;\n');
            fprintf(fid, '    y(i) = y_lin;\n\n');
            fprintf(fid, '    da1_dn1 = 1 - a1.^2;\n');
            fprintf(fid, '    J_hidden = (W2 .* da1_dn1'') * W1;  %% 1x2\n');
            fprintf(fid, '    dy_du_n = J_hidden / out_gain;      %% 1x2\n');
            fprintf(fid, '    du_n_du = diag(in_gain);\n');
            fprintf(fid, '    grad_u = dy_du_n * du_n_du;         %% 1x2, order [x; p]\n');
            fprintf(fid, '    dy_dx(i) = grad_u(1);\n');
            fprintf(fid, '    dy_dp(i) = grad_u(2);\n');
            fprintf(fid, 'end\n\n');
            fprintf(fid, 'end\n');

            fclose(fid);
            fprintf('NN code written to %s\\%s.m\n', outputDir, funcName);
        end

        %---------------------- Public API ----------------------
        function obj = addProperty(obj, key)
            key = obj.normalizeKeys({key}); key = key{1};
            if isfield(obj.Props, key), return; end

            if obj.InputMode == "PH"
                G = obj.gridProps(key, 'P', obj.Pressure, 'H', obj.Xgrid);
            else
                G = obj.gridProps(key, 'P', obj.Pressure, 'T', obj.Xgrid);
            end
            G = inpaint_nans(G, 1);

            if obj.SmoothIter > 0
                G = obj.smoothGrid(G, obj.SmoothIter);
            end

            obj.Props.(key) = G;

            if strcmp(key,'D')
                obj.SmoothedDensity = obj.Props.D; % mirrors current density grid
            end
        end

        function plotSurface(obj, key, logscale)
            if nargin < 3, logscale = false; end
            key = obj.normalizeKeys({key}); key = key{1};
            assert(isfield(obj.Props,key), 'Property "%s" not stored. Call addProperty first.', key);

            if strcmp(obj.InputMode,'PH'), X = obj.Enthalpy; xlab = 'Enthalpy (J/kg)';
            else,                         X = obj.Temperature; xlab = 'Temperature (K)';
            end
            Z = obj.Props.(key);

            figure; surf(X, obj.Pressure, Z, 'EdgeColor','none');
            xlabel(xlab); ylabel('Pressure (Pa)'); title([key ' Surface (' obj.InputMode ')']);
            shading interp; colorbar;
            if logscale, set(gca,'YScale','log'); end

            hold on;
            max_z = max(Z(:));
            sat = obj.SaturationLines;
            if strcmp(obj.InputMode,'PH')
                plot3(sat(1,:), sat(3,:), max_z * ones(size(sat(1,:))), 'k-', 'LineWidth', 2);
                plot3(sat(2,:), sat(3,:), max_z * ones(size(sat(2,:))), 'k-', 'LineWidth', 2);
            else
                plot3(sat(1,:), sat(3,:), max_z * ones(size(sat(1,:))), 'k-', 'LineWidth', 2);
            end
            view(0, 90);
            grid off;

        end

        function obj = trainNeuralNetwork(obj, key, net_width)
            key = obj.normalizeKeys({key}); key = key{1};
            assert(isfield(obj.Props,key), 'Property "%s" not stored.', key);

            Z  = obj.Props.(key);
            X1 = strcmp(obj.InputMode,'PH') * obj.Enthalpy + strcmp(obj.InputMode,'PT') * obj.Temperature;
            X2 = obj.Pressure;

            net = feedforwardnet(net_width, 'trainbr');
            net.layers{1}.transferFcn = 'tansig';
            net.trainParam.epochs = 10000;
            net.trainParam.time   = 60*5;
            [net, ~] = train(net, [X1(:)'; X2(:)'], Z(:)', 'useGPU', 'no');

            obj.ModelNets.(key) = net;  % store
        end

        %---------------------- Internals ----------------------
        function keylist = normalizeKeys(~, keylist)
            for i = 1:numel(keylist)
                k = string(keylist{i});
                switch lower(k)
                    case {'cp','cp_mass','cpm'}
                        keylist{i} = 'Cpmass';   % J/kg/K
                    case {'cv','cv_mass','cvm'}
                        keylist{i} = 'Cvmass';   % J/kg/K
                    otherwise
                        keylist{i} = char(k);
                end
            end
        end

        function G = gridProps(obj, outkey, key1, val1, key2, val2)
            G = NaN(size(val1));
            for n = 1:numel(val1)
                try
                    G(n) = double(py.CoolProp.CoolProp.PropsSI( ...
                        outkey, key1, val1(n), key2, val2(n), obj.FluidName));
                catch
                    G(n) = NaN;
                end
            end
        end

        function P_range = defaultPressureRange(obj, N)
            Pmin = 101325; % ~1 atm
            Pcrit = double(py.CoolProp.CoolProp.PropsSI('Pcrit', obj.FluidName));
            P_range = logspace(log10(Pmin), log10(Pcrit), N);
        end

        function H_range = defaultEnthalpyRange(obj, P_range, N)
            H_min = double(py.CoolProp.CoolProp.PropsSI('H','P',P_range(1),'Q',0,obj.FluidName));
            H_max = -inf;
            for P = P_range
                try
                    Hv = double(py.CoolProp.CoolProp.PropsSI('H','P',P,'Q',1,obj.FluidName));
                    Hl = double(py.CoolProp.CoolProp.PropsSI('H','P',P,'Q',0,obj.FluidName));
                    H_max = max([H_max, Hv, Hl]);
                catch
                end
            end
            H_range = linspace(H_min, H_max, N);
        end

        function T_range = defaultTemperatureRange(obj, P_range, N)
            Tcrit = double(py.CoolProp.CoolProp.PropsSI('Tcrit', obj.FluidName));
            try
                Ts_min = double(py.CoolProp.CoolProp.PropsSI('T','P',P_range(1),'Q',0,obj.FluidName));
            catch
                Ts_min = double(py.CoolProp.CoolProp.PropsSI('Tmin', obj.FluidName));
            end
            T_range = linspace(Ts_min, Tcrit, N);
        end

        function sat = generateSaturationLines(obj)
            p = unique(obj.Pressure(:))'; N = numel(p);
            sat = NaN(3, N);
            if strcmp(obj.InputMode,'PH')
                for i = 1:N
                    Pi = p(i);
                    try
                        hv = py.CoolProp.CoolProp.PropsSI('H','P',Pi,'Q',1,obj.FluidName);
                        hl = py.CoolProp.CoolProp.PropsSI('H','P',Pi,'Q',0,obj.FluidName);
                        sat(1,i) = double(hv);
                        sat(2,i) = double(hl);
                        sat(3,i) = Pi;
                    catch
                    end
                end
                % critical point
                try
                    Pc = double(py.CoolProp.CoolProp.PropsSI('Pcrit', obj.FluidName));
                    Tc = double(py.CoolProp.CoolProp.PropsSI('Tcrit', obj.FluidName));
                    hc = double(py.CoolProp.CoolProp.PropsSI('H','P',Pc,'T',Tc,obj.FluidName));
                    sat(:,end+1) = [hc; hc; Pc];
                catch
                end
                sat = fillmissing(sat,'linear',2);
            else
                for i = 1:N
                    Pi = p(i);
                    try
                        Ts = py.CoolProp.CoolProp.PropsSI('T','P',Pi,'Q',0,obj.FluidName);
                        sat(1,i) = double(Ts);
                        sat(3,i) = Pi;
                    catch
                    end
                end
                try
                    Pc = double(py.CoolProp.CoolProp.PropsSI('Pcrit', obj.FluidName));
                    Tc = double(py.CoolProp.CoolProp.PropsSI('Tcrit', obj.FluidName));
                    sat(:,end+1) = [Tc; NaN; Pc];
                catch
                end
                sat = fillmissing(sat,'linear',2);
            end
        end

        function S = smoothGrid(~, G, k)
            S = G;
            for i = 1:k
                S = movmean(S, 3, 2, 'omitnan','Endpoints','fill'); S = inpaint_nans(S);
                S = movmean(S, 3, 1, 'omitnan','Endpoints','fill'); S = inpaint_nans(S);
            end
        end
    end
end
