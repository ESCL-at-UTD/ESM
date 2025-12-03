function symData = sp_pipe_with_Q(symData ,nIn,nOut)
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
symData.addTTTsym("state", "P");
symData.addTTTsym("state", "T");
% Upstream
symData.addTTTsym("upstream", "P_in", "Pressure");
symData.addTTTsym("upstream", "T_in", "Temperature");
symData.addTTTsym("upstream", "Q", "Power");

% Downstream
symData.addTTTsym("downstream", "Mdot_down", "Massflow");

% Algebraic variables
symData.addTTTsym("alg", "Mdot");

% External Functions
opts_rho = struct("Handle", @jet_A_rho, "Inputs", [P,T], "LinFlag", true);
symData.addTTTsym("extern", "Rho", opts_rho);


opts_rho = struct("Handle", @jet_A_cp, "Inputs", [P,T], "LinFlag", true);
symData.addTTTsym("extern", "Cp", opts_rho);
%% Connection Types

upConnections(1).inputs = {P_in,T_in,[]};
upConnections(1).outputs = {P,T,Mdot};
upConnections(1).units = {"Pressure","Temperature","Massflow"};

upConnections(2).inputs = {Q,[]};
upConnections(2).outputs = {[], T};
upConnections(2).units = {"Power","Temperature"};

downConnections(1).inputs = {[],[],Mdot_down};
downConnections(1).outputs = {P, T, Mdot};
downConnections(1).units = {"Pressure","Temperature","Massflow"};




options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

%% Calculations

g           = 9.81;                 % Gravitational acceleration [m/s^2]
A_cross     = pi*D^2/4;             % Cross sectional area
dP          = (P_in-P);    % Pressure differential [Pa]
dP          = dP + Rho*g*dH;        % Pressure differential corrected for hieght
um          = sign(dP)*sqrt_Lip(2*abs(dP)/(Rho*(f*L/D+KL)));    % Fluid velocity [m/s]

% Calculate outputs
Mdot        = um*Rho*A_cross;       % Mass flow rate [kg/s]


% Constants and Conversions
V       = L*pi*D^2/4;           % Volume


% Calculate state derivatives
T_dot = Mdot*(T_in-T)/(V*Rho) + Q/(V*Rho*Cp);  % Pipe outlet temperature
P_dot = (Mdot-Mdot_down)/(V*Rho*(1/E_fluid+D*(1-v/2)/(t*E)));   % Pipe outlet pressure


%% Save Variable Info
x_dot  = [P_dot,T_dot];
alg_eqs = [Mdot];
symData.setEquations(x_dot, alg_eqs);
end


