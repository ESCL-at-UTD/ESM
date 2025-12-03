function symData = source(symData)
    %% Variable Declaration
    
    % Add input variables
    symData = addTTTsym(symData,"state","P");
    symData = addTTTsym(symData, "state", "h");


    %% Define which symbolics are avaiable for neighbors for a given connection type
    upConnections(1).inputs = {};
    upConnections(1).outputs = {};
    upConnections(1).units = {};


    downConnections(1).inputs = {[],[],[]};
    downConnections(1).outputs = {P, h, []};
    downConnections(1).units = {"Pressure","Enthalpy","Massflow"};



options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)


    x_dot = [0,0];
    alg_eqs = [];

    %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();
end


