function symData = pump_mv(symData)
%% Variable Declaration

% Add input variables
symData = addESMsym(symData,"input","V");
symData = addESMsym(symData, "input", "Qin");

% Add parameter variables
symData = addESMsym(symData, "parameter", "D");
symData = addESMsym(symData, "parameter", "L");
symData = addESMsym(symData, "parameter", "fac");
symData = addESMsym(symData, "parameter", "a1");
symData = addESMsym(symData, "parameter", "a2");
symData = addESMsym(symData, "parameter", "a3");

% Add state variables
symData = addESMsym(symData, "state", "P");
symData = addESMsym(symData, "state", "h");
symData = addESMsym(symData, "state", "Mdot");

% Add upstream variables

symData = addESMsym(symData, "upstream", "P_in");
symData = symData.addESMsym("upstream", "h_in");


% Add downstream variables
symData = addESMsym(symData, "downstream", "h_out");
symData = addESMsym(symData, "downstream", "Mdot_out");


% options_rho = struct("Handle", @R134a_Density_Calculator, ["P", "h"], "LinFlag", "true");
% Add extern variables with options
options_rho = struct("Handle", @R134a_Density_Calculator, "Inputs", [P,h], "LinFlag", "true");

symData = addESMsym(symData, "extern", "rho", options_rho);

options_d_P = struct("Handle", @R134a_Density_diff_P_Calculator, "Inputs", [P,h], "LinFlag", "true");
symData = addESMsym(symData, "extern", "d_P", options_d_P);

options_d_h = struct("Handle", @R134a_Density_diff_H_Calculator, "Inputs", [P,h], "LinFlag", "true");
symData = addESMsym(symData, "extern", "d_h", options_d_h);

options_rho_in = struct("Handle", @R134a_Liquid_Density_Calculator, "Inputs", [P_in], "LinFlag", "true");
symData = addESMsym(symData, "extern", "rho_in", options_rho_in);

% options_h_in = struct("Handle", @R134a_Liquid_Enthalpy_Calculator, "Inputs", [P_in], "LinFlag", "true");
% symData = addESMsym(symData, "extern", "h_in", options_h_in);

options_sigm_sc_mdot = struct("Handle", @SigM_scaled, "Inputs", [Mdot], "LinFlag", "false");
symData = addESMsym(symData, "extern", "sigm_sc_mdot", options_sigm_sc_mdot);

% options_sigm_sc_mdot_out = struct("Handle", @SigM_scaled, "Inputs", [Mdot_out], "LinFlag", "false");
% symData = addESMsym(symData, "extern", "sigm_sc_mdot_out", options_sigm_sc_mdot_out);


%% Define which symbolics are avaiable for neighbors for a given connection type


upConnections(1).inputs = {P_in,h_in,[]};
upConnections(1).outputs = {P, h, Mdot};
upConnections(1).units = {"Pressure","Enthalpy","Massflow"};

downConnections(1).inputs = {[],h_out,Mdot_out};
downConnections(1).outputs = {P, h, Mdot};
downConnections(1).units = {"Pressure","Enthalpy","Massflow"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

%
% options_connections.Syms =  {[P, h, Mdot]};
% options_connections.Names = {["Pressure","Enthalpy","Massflow"]};
% symData = symData.addOpenConnections(options_connections);
%

%% Massflow Rate Calculation
g = 9.81; % Acceleration due to gravity (m/s^2)
Ac = pi*D^2/4;
beta = fac;

I1 = d_h*(h*(Mdot-Mdot_out) + (SigM(Mdot_out)*Mdot_out*h-SigM(Mdot)*Mdot*h_in) + (SigM(-Mdot)*-Mdot*h-SigM(-Mdot_out)*-Mdot_out*h_out)) - (d_h*Qin) + (rho*(Mdot-Mdot_out));
I2 = d_P*(h*(Mdot_out-Mdot) + (SigM(Mdot)*Mdot*h_in-SigM(Mdot_out)*Mdot_out*h) + (SigM(-Mdot_out)*-Mdot_out*h_out-SigM(-Mdot)*-Mdot*h)) + (d_P*Qin) + (Mdot-Mdot_out);
I3 = ((d_P*rho) + d_h)*Ac*L*beta;
I4 = ((d_P*rho) + d_h)*Ac*L*beta;

P_dot = I1/I3;
h_dot = I2/I4;

rho_m = 1225.965;

H = (a1 + a2*(P-P_in) + a3*(V));
H = tanh_sq(H)*H;

Ac_in = (pi/4)*0.0127^2;

Mddot = ((P_in-P)*Ac)/(L*beta) + (rho_m*g*(H)*Ac)/(L*beta) - ((Mdot^2)/((rho_in)*Ac_in*L*beta))*sigm_sc_mdot*3.8 + ((Mdot_out^2)/((rho)*Ac*L*beta))*SigM_scaled(Mdot_out);

x_dot = [P_dot, h_dot, Mddot];
alg_eqs = [];

%% Save Variable Info
symData = symData.setEquations(x_dot, alg_eqs);
 
end
