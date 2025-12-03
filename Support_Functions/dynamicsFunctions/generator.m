function symData = generator(symData)
%% Variable Declaration
% Inputs
symData.addTTTsym("input", "omega");
% Parameters
symData.addTTTsym("parameter", "alpha1");
symData.addTTTsym("parameter", "beta1");
symData.addTTTsym("parameter", "Voltage");

% States
% Upstream
% Downstream
% Algebraic variables
symData.addTTTsym("alg", "Power");
% External Functions


upConnections(1).inputs = {};
upConnections(1).outputs = {};
upConnections(1).units = {};

downConnections(1).inputs = {[],[]};
downConnections(1).outputs = {Voltage,Power};
downConnections(1).units = {"Voltage","Power"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

%% Calculation
Power = alpha1*omega+beta1*Voltage;


%% Save Variable Info
x_dot  = [];
alg_eqs = [Power];
symData.setEquations(x_dot, alg_eqs);
end