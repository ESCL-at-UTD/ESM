classdef nonlinSim < handle

    %NONLINSIM  Open-loop nonlinear simulation with selectable solver.
    % - Externals are evaluated via: externalFunctionWrapper(funcNameChar, num2cell(x(idx)))
    % - Core model functions are provided as handles in nl_struct.xdotFcn / .algFcn
    % - Solver can be 'ode1' (Euler) or any MATLAB ODE solver ('ode45', @ode23t, …)
    %
    % Required nl_struct fields:
    %   tstart, tend, dt
    %   x_init                (state vector)
    %   num_inputs
    %   extern_functions_length
    %   extern_update_rate    (in samples; ZOH period = extern_update_rate * dt)
    %   indicies              (cell array of state-index vectors, length = nExt)
    %   funcHandles           (cell array of CHAR function names for externals)
    %   params
    %   alg_length
    %   xdotFcn               (@TTT_xdot_func) signature: (params,x_row,ext_row,u_row)->row
    %   algFcn                (optional) same signature
    %   TTT_name              (optional, kept for compatibility)

    properties
        % Time/grid
        tstart
        tend
        dt
        t

        % States & derivatives
        x_init
        x
        x_dot

        % Inputs
        u

        % Parameters
        params

        % Externals
        extern_vals
        extern_functions_length
        extern_update_rate
        indicies              % cell of index vectors
        funcHandles           % cell of CHAR names (for externalFunctionWrapper)

        % Algebraic
        alg_vals
        alg_length

        % Core model functions (handles)
        xdotFcn
        algFcn

        % Misc
        TTT_name = ''

        % Internal
        simUID  uint32 = uint32(0)
    end

    methods
        function obj = nonlinSim(nl_struct)
            % Constructor
            obj.tstart = nl_struct.tstart;
            obj.tend   = nl_struct.tend;
            obj.dt     = nl_struct.dt;
            obj.t      = obj.tstart:obj.dt:obj.tend;

            obj.x_init = nl_struct.x_init(:);
            nx         = numel(obj.x_init);
            Nt         = numel(obj.t);

            obj.x      = zeros(nx, Nt);
            obj.x_dot  = zeros(nx, Nt);

            obj.u      = zeros(nl_struct.num_inputs, Nt);

            obj.params = nl_struct.params;

            obj.extern_functions_length = nl_struct.extern_functions_length;
            obj.extern_update_rate      = nl_struct.extern_update_rate;
            obj.indicies                = nl_struct.indicies;

            % Ensure extern func "handles" are CHAR names
            if isstring(nl_struct.funcHandles)
                obj.funcHandles = cellstr(nl_struct.funcHandles);
            else
                obj.funcHandles = nl_struct.funcHandles;
            end

            obj.alg_length = nl_struct.alg_length;
            obj.alg_vals   = zeros(obj.alg_length, Nt);

            obj.extern_vals = zeros(obj.extern_functions_length, Nt);

            obj.xdotFcn   = nl_struct.xdotFcn;
            if isfield(nl_struct,'algFcn')
                obj.algFcn = nl_struct.algFcn;
            else
                obj.algFcn = [];
            end

            if isfield(nl_struct,'TTT_name')
                obj.TTT_name = char(nl_struct.TTT_name);
            end
        end

function [obj , duration]  = simOpenLoop(obj, U, solver, options)
    % SIMOPENLOOP  Open-loop simulation with selectable solver.
    % U: m×Nt numeric (on obj.t) or function handle @(t)->m×1
    % solver: 'ode1' (Euler) or any MATLAB solver name/handle
    % options: odeset(...)

 

    if nargin < 3 || isempty(solver),  solver  = 'ode1'; end
    if nargin < 4, options = []; end

    % Store input
    obj.u = U;

    % Sizes & sanity checks
    nx   = numel(obj.x_init);
    Nt   = numel(obj.t);
    nExt = obj.extern_functions_length;

    nonlinSim.validateIndices(nx, obj.indicies);

    % Initial condition
    obj.x(:,1) = obj.x_init;

    % Choose solver
    if isa(solver,'function_handle')
        solverFcn = solver;
        solverKey = '';
    else
        solverKey = lower(char(solver));
        switch solverKey
            case 'ode1'
                solverFcn = []; % local Euler path below
            case 'ode45', solverFcn = @ode45;
            case 'ode23', solverFcn = @ode23;
            case 'ode113', solverFcn = @ode113;
            case 'ode15s', solverFcn = @ode15s;
            case 'ode23s', solverFcn = @ode23s;
            case 'ode23t', solverFcn = @ode23t;
            otherwise
                error('nonlinSim:UnknownSolver','Unknown solver "%s".', char(solver));
        end
    end

    % ----------------------------
    % Path A: 'ode1' (Euler, fixed-step)
    % ----------------------------
    if isempty(solverFcn)
        % Initialize externals at k=1
        held_ext = zeros(nExt,1);
        for j = 1:nExt
            inputs = num2cell(obj.x(obj.indicies{j},1));
            held_ext(j) = externalFunctionWrapper(obj.funcHandles{j}, inputs);
        end
        obj.extern_vals(:,1) = held_ext;

        % Main loop
        for k = 1:Nt-1
            % Update externals at ZOH boundaries
            if k > 1 && mod(k-1, obj.extern_update_rate) == 0
                for j = 1:nExt
                    inputs = num2cell(obj.x(obj.indicies{j},k));
                    held_ext(j) = externalFunctionWrapper(obj.funcHandles{j}, inputs);
                end
            end
            obj.extern_vals(:,k) = held_ext;

            uk = nonlinSim.getU_ZOH(obj.t(k), obj.tstart, obj.dt, obj.u);

            % Derivative
            dx_row = obj.xdotFcn(obj.params, obj.x(:,k).', held_ext.', uk.');
            dx     = dx_row().';  % preserve your original calling convention
            obj.x_dot(:,k) = dx;

            % Fail if derivative is bad
            if any(~isfinite(dx))
                obj = obj.fillNaNFrom_(obj, k);     % NaN x(k+1:end), x_dot(k:end)
                
                return
            end

            % Step
            x_next = obj.x(:,k) + obj.dt * dx;

            % Fail if new state is bad
            if any(~isfinite(x_next))
                obj.x(:,k+1) = NaN;      % mark the first bad sample too
                obj = obj.fillNaNFrom_(obj, k+1);    % and everything after
                
                return
            end

            obj.x(:,k+1) = x_next;

            if ~isempty(obj.algFcn)
                obj.alg_vals(:,k) = obj.algFcn(obj.params, obj.x(:,k).', held_ext.', uk.').';
            end
        end

        % Final sample bookkeeping
        obj.extern_vals(:,Nt) = held_ext;
        obj.x_dot(:,Nt)       = obj.x_dot(:,max(1,Nt-1));
        if ~isempty(obj.algFcn)
            ukN = nonlinSim.getU_ZOH(obj.t(Nt), obj.tstart, obj.dt, obj.u);
            obj.alg_vals(:,Nt) = obj.algFcn(obj.params, obj.x(:,Nt).', held_ext.', ukN.').';
        end
       
        return
    end

    % ---------------------------------
    % Path B: Built-in variable-step solver
    % ---------------------------------
    % Set up persistent RHS context
    Ts = obj.extern_update_rate * obj.dt;

    obj.simUID = obj.simUID + 1;

    if isa(U,'function_handle')
        u_is_func = true;  uFcn = U; Umat = zeros(size(obj.u)); % not used
    else
        u_is_func = false; uFcn = []; Umat = obj.u;
    end

    nonlinSim.rhsSetup( ...
        obj.params, obj.xdotFcn, ...
        obj.tstart, obj.dt, Ts, ...
        obj.indicies, obj.funcHandles, ...
        Umat, u_is_func, uFcn, ...
        obj.extern_functions_length, obj.simUID);

    % Force outputs on the grid obj.t
    tspan = obj.t(:).';
    x0    = obj.x(:,1);

    % Try/catch to catch solver crashes
    try
        if isempty(options)
            [tout, yout] = solverFcn(@nonlinSim.rhsFcn, tspan, x0);
        else
            [tout, yout] = solverFcn(@nonlinSim.rhsFcn, tspan, x0, options);
        end
    catch
        % Solver crashed: keep t grid, NaN the remainder after the IC
        obj.x(:,2:Nt)     = NaN;
        obj.x_dot(:,:)    = NaN;
        if ~isempty(obj.alg_vals),   obj.alg_vals(:,:)   = NaN; end
        if ~isempty(obj.extern_vals),obj.extern_vals(:,:)= NaN; end

        return
    end

    % yout: Nt×nx, tout: Nt×1
    obj.t = tout(:).';
    obj.x = yout.';  % nx×Nt

    % Rebuild extern_vals, x_dot, alg_vals on the grid using externalFunctionWrapper
    held_ext = zeros(nExt,1);
    for j = 1:nExt
        inputs = num2cell(obj.x(obj.indicies{j},1));
        held_ext(j) = externalFunctionWrapper(obj.funcHandles{j}, inputs);
    end
    obj.extern_vals(:,1) = held_ext;

    for k = 1:Nt
        if k > 1 && mod(k-1, obj.extern_update_rate) == 0
            for j = 1:nExt
                inputs = num2cell(obj.x(obj.indicies{j},k));
                held_ext(j) = externalFunctionWrapper(obj.funcHandles{j}, inputs);
            end
        end
        obj.extern_vals(:,k) = held_ext;

        uk = nonlinSim.getU_ZOH(obj.t(k), obj.tstart, obj.dt, obj.u);
        dx_row = obj.xdotFcn(obj.params, obj.x(:,k).', held_ext.', uk.');
        obj.x_dot(:,k) = dx_row(:);

        % If derivative becomes non-finite mid-rebuild, NaN the tail
        if any(~isfinite(obj.x_dot(:,k))) || any(~isfinite(obj.x(:,k)))
            obj = obj.fillNaNFrom_(obj, k);
   
            return
        end

        if ~isempty(obj.algFcn)
            obj.alg_vals(:,k) = obj.algFcn(obj.params, obj.x(:,k).', held_ext.', uk.').';
        end
    end

end

        function plot(obj, what)
            if nargin < 2 || isempty(what), what = 'x'; end
            what = lower(string(what));

            switch what
                case "x"
                    obj.plotMatrixSeries(obj.t, obj.x, 'States x', 'x_i');
                case "u"
                    Ugrid = nonlinSim.getUGrid(obj);
                    obj.plotMatrixSeries(obj.t, Ugrid, 'Inputs u', 'u_i');
                case "extern"
                    if obj.extern_functions_length == 0
                        warning('No externals to plot.'); return;
                    end
                    obj.plotMatrixSeries(obj.t, obj.extern_vals, 'External signals', 'ext_j');
                case "alg"
                    if obj.alg_length == 0
                        warning('No algebraic values to plot.'); return;
                    end
                    obj.plotMatrixSeries(obj.t, obj.alg_vals, 'Algebraic equations', 'alg_k');
                case "all"
                    obj.plotMatrixSeries(obj.t, obj.x, 'States x', 'x_i');
                    Ugrid = nonlinSim.getUGrid(obj);
                    obj.plotMatrixSeries(obj.t, Ugrid, 'Inputs u', 'u_i');
                    if obj.extern_functions_length > 0
                        obj.plotMatrixSeries(obj.t, obj.extern_vals, 'External signals', 'ext_j');
                    end
                    if obj.alg_length > 0
                        obj.plotMatrixSeries(obj.t, obj.alg_vals, 'Algebraic equations', 'alg_k');
                    end
                otherwise
                    error('nonlinSim:BadPlotSelector','Unknown plot selector "%s".', what);
            end
        end
    end

    methods (Static, Access=private)
       function plotMatrixSeries( t, Y, figTitle, baseLabel)
        % Auto-fix orientation mismatches (Y as Nt×n vs n×Nt)
        t = t(:).';                         % ensure row
        [r, c] = size(Y);

        % If columns don't match time but rows do, transpose
        if c ~= numel(t) && r == numel(t)
            Y = Y.';  [r, c] = size(Y);
        end

        % Final check
        if c ~= numel(t)
            error('nonlinSim:PlotSizeMismatch', ...
                'Time length (%d) and data width (%d) mismatch for "%s".', ...
                numel(t), c, figTitle);
        end

        % Plot
        figure('Name', figTitle); hold on; grid on;
        for i = 1:r
            plot(t, Y(i,:));
        end
        hold off;
        xlabel('t'); ylabel(baseLabel); title(figTitle);
        lgd = arrayfun(@(k) sprintf('%s(%d)', baseLabel, k), 1:r, 'UniformOutput', false);
        legend(lgd, 'Location', 'bestoutside');
    end
        function uk = getU_ZOH(tq, t0, dt, U)
            % Return u(tq) using ZOH on grid {t0 + k*dt} or evaluate U(t) if handle.
            if isa(U,'function_handle')
                ucol = U(tq); uk = ucol(:);
                return
            end
            k = floor((tq - t0)/dt) + 1;
            k = max(1, min(size(U,2), k));
            uk = U(:,k);
        end

    function obj = fillNaNFrom_(obj, k)
        % Set remaining samples to NaN after (and including where appropriate) index k
        Nt = numel(obj.t);

        % x: NaN from k+1 .. Nt (the future states)
        if k+1 <= Nt
            obj.x(:, k+1:Nt) = NaN;
        end

        % x_dot: NaN from k .. Nt (derivative is already invalid at k)
        obj.x_dot(:, k:Nt) = NaN;

        % Keep arrays consistent (optional but useful)
        if ~isempty(obj.alg_vals)
            obj.alg_vals(:, k:Nt) = NaN;
        end
        if ~isempty(obj.extern_vals)
            obj.extern_vals(:, k:Nt) = NaN;
        end
    end



        function validateIndices(nx, indicies)
            nExt = numel(indicies);
            for j = 1:nExt
                idx = indicies{j};
                if isempty(idx), continue; end
                if ~isvector(idx)
                    error('nonlinSim:IndicesNotVector', ... 
                        'indicies{%d} must be a vector of 1-based state indices.', j);
                end
                idx = idx(:);
                if any(idx < 1) || any(idx > nx)
                    error('nonlinSim:IndexOutOfRange', ...
                        'indicies{%d} = %s out of range for nx=%d.', j, mat2str(idx.'), nx);
                end
            end
        end

        function P = rhsStore(action, P_in)
            % Single persistent store used by rhsSetup and rhsFcn
            persistent Pstore
            if nargin == 0
                action = 'get';
            end
            switch action
                case 'set'
                    Pstore = P_in;
                    if nargout, P = Pstore; end
                case 'get'
                    if isempty(Pstore)
                        P = [];
                    else
                        P = Pstore;
                    end
                otherwise
                    error('nonlinSim:rhsStoreBadAction','Use ''set'' or ''get''.');
            end
        end

        function rhsSetup(params, xdotFcn, tstart, dt, Ts, indicies, funcNames, U, u_is_func, uFcn, nExt, simUID)
            % Pack context for RHS and store it.
            % xdotFcn is a HANDLE; funcNames is a cell of CHAR names for externals.
            P.params       = params;
            P.xdotFcn      = xdotFcn;
            P.tstart       = tstart;
            P.dt           = dt;
            P.Ts           = Ts;
            P.indicies     = indicies;     % cell
            P.funcNames    = funcNames;    % cell of char
            P.U            = U;
            P.u_is_func    = u_is_func;
            P.uFcn         = uFcn;
            P.nExt         = nExt;

            % Per-run state
            P.simUID       = simUID;
            P.last_bucket  = int32(-2147483648);
            P.held_ext     = zeros(nExt,1);
            P.inited       = false;

            nonlinSim.rhsStore('set', P);
        end

        function dxdt = rhsFcn(t, x)
            % ODE RHS: f(t,x) using persistent context + ZOH externals/inputs
            P = nonlinSim.rhsStore('get');
            if isempty(P) || ~isstruct(P)
                error('nonlinSim:rhsSetupNotCalled','rhsSetup must be called before rhsFcn.');
            end

            % First-call initialization
            if ~isfield(P,'inited') || ~P.inited
                P.held_ext = zeros(P.nExt,1);
                for j = 1:P.nExt
                    inputs = num2cell(x(P.indicies{j}));
                    P.held_ext(j) = externalFunctionWrapper(P.funcNames{j}, inputs);
                end
                P.last_bucket = int32(floor((t - P.tstart)/P.Ts));
                P.inited = true;
                nonlinSim.rhsStore('set', P);
            end

            % Update externals at ZOH boundaries
            bucket = int32(floor((t - P.tstart)/P.Ts));
            if bucket > P.last_bucket
                for j = 1:P.nExt
                    inputs = num2cell(x(P.indicies{j}));
                    P.held_ext(j) = externalFunctionWrapper(P.funcNames{j}, inputs);
                end
                P.last_bucket = bucket;
                nonlinSim.rhsStore('set', P);
            end

            % Input at time t
            if P.u_is_func
                uk = P.uFcn(t);  uk = uk(:).';
            else
                k  = floor((t - P.tstart)/P.dt) + 1;
                if k < 1, k = 1; end
                Nt = size(P.U,2);
                if k > Nt, k = Nt; end
                uk = P.U(:,k).';
            end

            dx_row = P.xdotFcn(P.params, x.', P.held_ext.', uk);
            dxdt   = dx_row(:);
        end
    end
end
