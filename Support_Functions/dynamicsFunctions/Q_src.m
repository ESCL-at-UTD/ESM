function symData = Q_src(symData)


    % States
    symData.addESMsym("state", "Q");

    %% Connection Types
    
upConnections(1).inputs = {};
upConnections(1).outputs = {};
upConnections(1).units = {};


downConnections(1).inputs = {[],[]};
downConnections(1).outputs = {Q,[]};
downConnections(1).units = {"Power","Temperature"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

    %% Calculations

     %% Save Variable Info
    x_dot  = [0];
    alg_eqs = [];
    symData.setEquations(x_dot, alg_eqs);
end