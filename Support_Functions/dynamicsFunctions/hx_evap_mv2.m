function symData = hx_evap_mv2(symData)

   %% Variable Declaration
    % Input Variables
    symData = symData.addTTTsym("input", "Qin");

    % Parameters
    symData = symData.addTTTsym("parameter", "D");
    symData = symData.addTTTsym("parameter", "L");
    symData = symData.addTTTsym("parameter", "fac");
    symData = symData.addTTTsym("parameter", "htc");
    symData = symData.addTTTsym("parameter", "m");
    symData = symData.addTTTsym("parameter", "Cp");
    symData = symData.addTTTsym("parameter", "As");

    % State Variables
    symData = symData.addTTTsym("state", "P");
    symData = symData.addTTTsym("state", "h");
    symData = symData.addTTTsym("state", "Mdot");
    symData = symData.addTTTsym("state", "Tw");
    symData = symData.addTTTsym("state", "Tshell");

    % Upstream and Downstream Variables
    symData = symData.addTTTsym("upstream", "P_in");
    symData = symData.addTTTsym("upstream", "h_in");

    symData = symData.addTTTsym("downstream", "h_out");
    symData = symData.addTTTsym("downstream", "Mdot_out");

    % Extern Variables with options
    options_rho = struct("Handle", @R134a_Density_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho", options_rho);

    options_dP = struct("Handle", @R134a_Density_diff_P_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_P", options_dP);

    options_dh = struct("Handle", @R134a_Density_diff_H_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_h", options_dh);

    options_rho_in = struct("Handle", @R134a_Density_Calculator, "Inputs", [P_in,h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho_in", options_rho_in);

    options_Tr = struct("Handle", @R134a_Temperature_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tr", options_Tr);

     %% Define which symbolics are avaiable for neighbors for a given connection type
% options_connections.Syms =  {[P, h, Mdot]};
% options_connections.Names = {["Pressure","Enthalpy","Massflow"]};
% symData = symData.addOpenConnections(options_connections);
% 
    upConnections(1).inputs = {P_in,h_in,[]};
upConnections(1).outputs = {P, h, Mdot};
upConnections(1).units = {"Pressure","Enthalpy","Massflow"};

downConnections(1).inputs = {[],h_out,Mdot_out};
downConnections(1).outputs = {P, h, Mdot};
downConnections(1).units = {"Pressure","Enthalpy","Massflow"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)
    %% Massflow Rate Calculation
    g = 9.81; % Acceleration due to gravity (m/s^2)
    Ac = pi*D^2/4;
    switch_P = 585000;
    switch_alpha = 2e-2;
    alpha = 1830;
    alpha_rs = 2000;
    alpha_ws = 0;
    alpha_sa = 0;
    alpha_f = alpha;
    alpha_2p = alpha;

    alpha = alpha_f*(1/(1+exp(switch_alpha*(P-switch_P)))) + alpha_2p*(1/(1+exp(-switch_alpha*(P-switch_P))));
    alpha_f = alpha_rs;
    alpha_2p = alpha_rs;

    alpha_rs = alpha_f*(1/(1+exp(switch_alpha*(P-switch_P)))) + alpha_2p*(1/(1+exp(-switch_alpha*(P-switch_P))));

    As_in = 0.0707;
    As_out = 0.12855;
    m_shell = 4.3321;
    Cp_shell = 900;

    As_ws = 3.538*10^-6;

    T_atm = 293;

    Qr = alpha*As*(Tw-Tr) + (alpha_rs*As_in*(Tshell-Tr));

    % Qr = htc.*As.*(Tw-Tr);
    Twdot = (1/(m*Cp))*(Qin-Qr);
    Tshell_dot = (1/(m_shell*Cp_shell))*(alpha_ws*As_ws*(Tw-Tshell) - (alpha_sa*As_out*(Tshell-T_atm)) - (alpha_rs*As_in*(Tshell-Tr)));

    Vol = 0.0002047;
    
    beta = fac;

     I1 = d_h*(h*(Mdot-Mdot_out) + (SiLU(Mdot_out)*h-SiLU(Mdot)*h_in) + (SiLU(-Mdot)*h-SiLU(-Mdot_out)*h_out)) - (d_h*Qr) + (rho*(Mdot-Mdot_out));
    I2 = d_P*(h*(Mdot_out-Mdot) + (SiLU(Mdot)*h_in-SiLU(Mdot_out)*h) + (SiLU(-Mdot_out)*h_out-SiLU(-Mdot)*h)) + (d_P*Qr) + (Mdot-Mdot_out);
    I3 = ((d_P*rho) + d_h)*Vol*beta;
    I4 = ((d_P*rho) + d_h)*Vol*beta;

    P_dot = I1/I3;
    h_dot = I2/I4;

    Ac_in = (pi/4)*0.00635^2;
    Ac_m = (Ac_in+Ac)/2;
fr1 = 3.147296566269340e-06;
    fr2 = 3.147296566269340e-06*0.24;

    fr = fr2*(1/(1+exp(switch_alpha*(rho-550)))) + fr1*(1/(1+exp(-switch_alpha*(rho-550))));
    %fr = fr1;
    fric = fr;

    Mddot = ((P_in - P)*Ac_m)/(L*beta) + ((Mdot^2)/((rho_in)*Ac_in*L*beta))*SigM_scaled(Mdot) - ((Mdot_out^2)/((rho)*Ac*L*beta))*SigM_scaled(Mdot_out) - fr*((Mdot^2)/((rho)*(Ac_in^2)*D*beta))*SigM_scaled(Mdot);

   

    % Mux state derivatives
    x_dot  = [P_dot,h_dot,Mddot,Twdot,Tshell_dot];
    alg_eqs = [];

        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();

end
