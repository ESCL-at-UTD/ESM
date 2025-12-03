function coefs = fitHyperplane(funcHandle, inputs, numinputs)
    % Number of input variables


    n = numinputs;
    
    % Convert varargin to a numeric vector
    x = zeros(1,numinputs);
    
    for i = 1:numinputs
        x(i) = inputs{i};
    end

    % Evaluate the function at the reference point
    y0 = externalFunctionWrapper(funcHandle,inputs); % Directly pass unpacked arguments
    
    % Perturb each dimension slightly to compute partial derivatives
    perturbation = 1.001; % Small factor for finite differences
    A = ones(n + 1, n + 1); % Augmented matrix for linear system
    b = zeros(n + 1, 1);

    for j = 1:n
        x_perturbed = x;
        x_perturbed(j) = x(j) * perturbation; % Slight perturbation
        
        % Convert perturbed x to cell array for function call
        x_perturbed_cell = num2cell(x_perturbed);
        y_perturbed = externalFunctionWrapper(funcHandle,x_perturbed_cell);

        A(j, 1:n) = x_perturbed;
        b(j) = y_perturbed;
    end

    % Include the original unperturbed point
    A(n + 1, 1:n) = x;
    b(n + 1) = y0;

    % Solve for coefficients
    coefs = A \ b;
end
