function x_init = findxinit2(subsystem, x_guess, u0, params, xdot_handle, x_lb, x_ub, penalty_weights, ~)
% FINDXINIT2  GlobalSearch soft-penalty optimization in normalized space,
%             then LSQ polish.  penalty_weights = [w_res, w_stab, w_dir].

  %% 1) Normalize into [0,1]
  x0n  = (x_guess - x_lb) ./ (x_ub - x_lb);
  lb_n = zeros(size(x0n));
  ub_n = ones (size(x0n));

  %% 2) Define objective in normalized space
  nVars = numel(x0n);
  objFun = @(xn) obj(xn);

  % Create problem structure for GlobalSearch
  problem = createOptimProblem('fmincon',...
    'objective', objFun,...
    'x0', x0n,...
    'lb', lb_n,...
    'ub', ub_n,...
    'options', optimoptions('fmincon', ...
        'Display','none', ...
        'Algorithm','sqp', ...
        'MaxFunctionEvaluations',1e5, ...
        'OptimalityTolerance',1e-10, ...
        'StepTolerance',1e-10));

  % Set up and run GlobalSearch
  gs = GlobalSearch('Display','off');
  [bestX, bestJ] = run(gs, problem);

  %% 3) Map back to real space
  x_real = x_lb + bestX .* (x_ub - x_lb);

  %% 4) LSQ polishing (optional post-optimization refinement)
  lsq_opts = optimoptions('lsqnonlin', ...
      'Display','none', ...
      'FunctionTolerance',1e-12, ...
      'StepTolerance',1e-12, ...
      'OptimalityTolerance',1e-12);
  x_init = lsqnonlin(@equil, x_real, x_lb, x_ub, lsq_opts);

  fprintf('  best GlobalSearch J = %.3e → lsqnonlin residual = %.3e\n', ...
          bestJ, norm(equil(x_init)));

  %% ───── Nested Functions ─────
  function J = obj(xn_col)
    xn    = reshape(xn_col,1,[]);
    x     = x_lb + xn .* (x_ub - x_lb);
    fx    = computeXdot(x);

    res2   = sum(fx.^2);
    Jmat   = fdJac(@computeXdot, x);
    eigsJ  = real(eig(Jmat));
    stabT  = sum(max(eigsJ,0).^2);


    J = penalty_weights(1)*res2 + ...
        penalty_weights(2)*stabT;

  end

  function F = equil(xrow)
    F = computeXdot(xrow);
  end

  function fx_row = computeXdot(xrow)
    H   = subsystem.simData.extern_functions;
    I   = subsystem.simData.indicies;
    ext = zeros(1,numel(H));
    for ii = 1:numel(H)
      args    = num2cell(xrow(I{ii}));
      ext(ii) = externalFunctionWrapper(H{ii}, args);
    end
    fx = xdot_handle(params, xrow, ext, u0);
    fx_row = reshape(fx,1,[]);
  end

  function J = fdJac(fun, xrow)
    x  = reshape(xrow,1,[]);
    f0 = fun(x);
    n  = numel(x);
    h  = 1e-6;
    J  = zeros(numel(f0),n);
    for jj = 1:n
      xp = x; xm = x;
      xp(jj) = xp(jj) + h;
      xm(jj) = xm(jj) - h;
      fp = fun(xp);
      fm = fun(xm);
      J(:,jj) = reshape(fp - fm,[],1);
    end
    J = J/(2*h);
  end
end
