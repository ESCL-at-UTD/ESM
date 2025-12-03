function symData = sp_sink(symData)
%% Variable Declaration

% Add input variables
symData = addTTTsym(symData,"state","Mdot");


%% Define which symbolics are avaiable for neighbors for a given connection type
% options_connections.Syms =  {[Mdot]};
% options_connections.Names = {["Massflow"]};
% symData = symData.addOpenConnections(options_connections);

upConnections(1).inputs = {[],[],[]};
upConnections(1).outputs = {[], [], Mdot};
upConnections(1).units = {"Pressure","Temperature","Massflow"};

downConnections(1).inputs = {};
downConnections(1).outputs = {};
downConnections(1).units = {};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)


x_dot = [0];
alg_eqs = [];

%% Save Variable Info
symData = symData.setEquations(x_dot, alg_eqs);
symData.saveToFile();
end
