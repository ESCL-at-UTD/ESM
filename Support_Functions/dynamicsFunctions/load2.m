function symData = load2(symData)
%% Variable Declaration
% Inputs
symData.addTTTsym("input", "power_disturbance");
% Parameters
symData.addTTTsym("parameter", "Voltage");
symData.addTTTsym("parameter", "eff2");
% States2

% Upstream

% Downstream

% Algebraic variables
symData.addTTTsym("alg", "real_power");
symData.addTTTsym("alg", "I");
% External Functions

%% Calculation

% options_connections.Upstream.Syms =  {[Voltage,real_power]};
% options_connections.Upstream.Names = {["Voltage","Power"]};
% 
% options_connections.Downstream.Syms =  {};
% options_connections.Downstream.Names = {};
% symData.addOpenConnections(options_connections)


upConnections(1).inputs = {[],[]};
upConnections(1).outputs = {Voltage,real_power};
upConnections(1).units = {"Voltage","Power"};

downConnections(1).inputs = {};
downConnections(1).outputs = {};
downConnections(1).units = {};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

%% Save Variable Info
real_power = eff2*power_disturbance;
I = real_power/Voltage;
x_dot  = [];
alg_eqs = [real_power,I];
symData.setEquations(x_dot, alg_eqs);
end
