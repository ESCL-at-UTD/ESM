function symData = battery(symData,nin,nout)
%% Variable Declaration
% Inputs
% Parameters
symData.addESMsym("parameter", "C_elec");
symData.addESMsym("parameter", "C_thermal");
% States
symData.addESMsym("state", "SOC");
symData.addESMsym("state", "T");
% Upstream
symData.addESMsym("upstream", "V_bus", "Voltage");
symData.addESMsym("upstream", "P_bus", "Power");
% Downstream
symData.addESMsym("upstream", "Q_cooling", "Power");
% Algebraic variables
symData.addESMsym("alg", "I");
symData.addESMsym("alg", "Q");
% External Functions
opts_eta = struct("Handle", @eta_bat, "Inputs", T, "LinFlag", true);
symData.addESMsym("extern", "eta", opts_eta);

%% Connection Types

% options_connections.Upstream.Syms = {[V_bus,P_bus]};
% options_connections.Downstream.Syms = {[Q_cooling,T]};
% 
% options_connections.Upstream.Names = {["Voltage","Power"]};
% options_connections.Downstream.Names = {["Power","Temperature"]};
% 
% symData.addOpenConnections(options_connections)

upConnections(1).inputs = {V_bus,P_bus};
upConnections(1).outputs = {[],[]};
upConnections(1).units = {"Voltage","Power"};

upConnections(2).inputs = {Q_cooling,[]};
upConnections(2).outputs = {[],T};
upConnections(2).units = {"Power","Temperature"};

downConnections(1).inputs = {};
downConnections(1).outputs = {};
downConnections(1).units = {};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

%% Calculation
I = P_bus/V_bus;
Q =  (1-eta)*abs(P_bus);                       % Heat generation [W]
SOC_dot   = (eta*P_bus)/(C_elec);
T_dot   = (Q+Q_cooling)/C_thermal;
%% Save Variable Info
x_dot  = [SOC_dot,T_dot];
alg_eqs = [I,Q];
symData.setEquations(x_dot, alg_eqs);
end




