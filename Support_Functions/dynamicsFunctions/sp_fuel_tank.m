function symData = sp_fuel_tank(symData)
%% Variable Declaration
% Inputs
symData.addTTTsym("input", "T_amb");
symData.addTTTsym("input", "Q");
% Parameters
symData.addTTTsym("parameter", "H");
symData.addTTTsym("parameter", "D");
symData.addTTTsym("parameter", "A_sa");

% States
symData.addTTTsym("state", "P");
symData.addTTTsym("state", "T");
symData.addTTTsym("state", "M");
% Upstream
symData.addTTTsym("upstream", "P_in", "Pressure");
symData.addTTTsym("upstream", "T_in", "Temperature");
symData.addTTTsym("upstream", "Mdot_in", "Pressure");
% Downstream
symData.addTTTsym("downstream", "Mdot_down", "Massflow");
% Algebraic variables
% symData.addTTTsym("alg", "Mdot");
% symData.addTTTsym("alg", "M");

% External Functions
opts_rho = struct("Handle", @jet_A_rho, "Inputs", [P,T], "LinFlag", true);
symData.addTTTsym("extern", "Rho", opts_rho);

opts_rho = struct("Handle", @jet_A_cp, "Inputs", [P,T], "LinFlag", true);
symData.addTTTsym("extern", "Cp", opts_rho);
%% Connection Types

upConnections(1).inputs = {P_in,T_in,Mdot_in};
upConnections(1).outputs = {P,T,[]};
upConnections(1).units = {"Pressure","Temperature","Massflow"};

downConnections(1).inputs = {[],[],Mdot_down};
downConnections(1).outputs = {P, T,[]};
downConnections(1).units = {"Pressure","Temperature","Massflow"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)



%% Calculations
% Constants and Conversions
A_cross = pi*D^2/4;             % Cross-sectional area
g       = 9.81;                 % Gravitational acceleration

% Calculate outputs
% h = 1000*(P-Pamb)/(Rho*g);      % Tank height
% M = Rho*A_cross*h;              % Tank mass

% Additional intermediate variable calculations
% A_ht    = pi*h*D;               % Heat transfer area          
A_ht = A_sa;

% Calculate state derivatives
T_dot = (Mdot_in*(T_in-T)-H*A_ht*(T-T_amb)/Cp + Q/Cp)/M; % Tank temperature
% P_dot  = (Mdot_in-Mdot_out)*g/(1000*A_cross);        % Tank pressure
M_dot = (Mdot_in-Mdot_down);


%% Save Variable Info
x_dot  = [0,T_dot,M_dot];
alg_eqs = [];
symData.setEquations(x_dot, alg_eqs);
end



