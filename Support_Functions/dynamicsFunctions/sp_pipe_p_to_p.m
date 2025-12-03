













function symData = sp_pipe_p_to_p(symData)
%% Variable Declaration
% Inputs

% Parameters
symData.addTTTsym("parameter", "f");
symData.addTTTsym("parameter", "D");
symData.addTTTsym("parameter", "L");
symData.addTTTsym("parameter", "KL");
symData.addTTTsym("parameter", "dH");
symData.addTTTsym("parameter", "E_fluid");
symData.addTTTsym("parameter", "t");
symData.addTTTsym("parameter", "E");
symData.addTTTsym("parameter", "v");

% States
symData.addTTTsym("state", "T");
% Upstream
symData.addTTTsym("upstream", "P_in", "Pressure");
symData.addTTTsym("upstream", "T_in", "Temperature");
% Downstream
symData.addTTTsym("downstream", "P_out", "Pressure");
symData.addTTTsym("downstream", "Mdot_down", "Massflow");

% Algebraic variables
symData.addTTTsym("alg", "Mdot");

% External Functions
opts_rho = struct("Handle", @jet_A_rho, "Inputs", [P_in,T], "LinFlag", true);
symData.addTTTsym("extern", "Rho", opts_rho);

%% Connection Types

upConnections(1).inputs = {P_in,T_in,[]};
upConnections(1).outputs = {[],T,Mdot};
upConnections(1).units = {"Pressure","Temperature","Massflow"};

downConnections(1).inputs = {P_out,[],Mdot_down};
downConnections(1).outputs = {[], T, Mdot};
downConnections(1).units = {"Pressure","Temperature","Massflow"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

%% Calculations

g           = 9.81;                 % Gravitational acceleration [m/s^2]
A_cross     = pi*D^2/4;             % Cross sectional area
dP          = (P_in-P_out);    % Pressure differential [Pa]
dP          = dP + Rho*g*dH;        % Pressure differential corrected for hieght
um          = sign(dP)*sqrt_Lip(2*abs(dP)/(Rho*(f*L/D+KL)));    % Fluid velocity [m/s]

% Calculate outputs
Mdot        = um*Rho*A_cross;       % Mass flow rate [kg/s]

% Constants and Conversions
V      = pi*D^2/4*L;            % Volume


% Calculate state derivatives
T_dot  = Mdot*(T_in-T)/(V*Rho);  % Pipe outlet temperature

%% Save Variable Info
x_dot  = [T_dot];
alg_eqs = [Mdot];
symData.setEquations(x_dot, alg_eqs);
end



