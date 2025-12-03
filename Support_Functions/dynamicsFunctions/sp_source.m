function symData = sp_source(symData)
%% Variable Declaration

% Add input variables
symData.addTTTsym("state","P");
symData = addTTTsym(symData, "state", "T");


%% Define which symbolics are avaiable for neighbors for a given connection type
% options_connections.Syms =  {[P, T]};
% options_connections.Names = {["Pressure","Temperature"]};
% symData = symData.addOpenConnections(options_connections);


upConnections(1).inputs = {};
upConnections(1).outputs = {};
upConnections(1).units = {};

downConnections(1).inputs = {[],[],[]};
downConnections(1).outputs = {P, T,[]};
downConnections(1).units = {"Pressure","Temperature","Massflow"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

x_dot = [0,0];
alg_eqs = [];

%% Save Variable Info
symData = symData.setEquations(x_dot, alg_eqs);
symData.saveToFile();
end
