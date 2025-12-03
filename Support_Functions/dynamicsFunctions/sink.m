function symData = sink(symData)
    %% Variable Declaration
    
    % Add input variables
    symData = addTTTsym(symData,"state","Mdot");
    symData = addTTTsym(symData, "state", "h");


    %% Define which symbolics are avaiable for neighbors for a given connection type
    upConnections(1).inputs = {[],[],[]};
    upConnections(1).outputs = {[],h,Mdot};
    upConnections(1).units = {"Pressure","Enthalpy","Massflow"};


    downConnections(1).inputs = {};
    downConnections(1).outputs = {};
    downConnections(1).units = {};

    options.upConnections = upConnections;
    options.downConnections = downConnections;
    symData.addConnections(options)

    x_dot = [0,0];
    alg_eqs = [];

    %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();
end
