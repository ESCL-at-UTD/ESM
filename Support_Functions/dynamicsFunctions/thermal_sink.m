function symData = thermal_sink(symData)
%% Variable Declaration


% Add input variables
symData = addTTTsym(symData,"alg","Q");
symData = addTTTsym(symData,"parameter","h");
symData = addTTTsym(symData,"parameter","A");
symData = addTTTsym(symData,"parameter","Tamb");

symData = addTTTsym(symData,"upstream","T");

%% Define which symbolics are avaiable for neighbors for a given connection type

downConnections(1).inputs = {[],T};
downConnections(1).outputs = {Q,Tamb};
downConnections(1).units = {"Power","Temperature"};

upConnections(1).inputs = {};
upConnections(1).outputs = {};
upConnections(1).units = {};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

x_dot = [];
alg_eqs = [h*A*(Tamb-T)];

%% Save Variable Info
symData = symData.setEquations(x_dot, alg_eqs);
symData.saveToFile();
end
