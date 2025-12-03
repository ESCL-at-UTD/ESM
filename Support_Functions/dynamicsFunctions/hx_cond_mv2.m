function symData = hx_cond_mv2(symData)

    %% Variable Declaration
    % Input Variables
    symData = symData.addTTTsym("input", "Tw");

    % Parameters
    symData = symData.addTTTsym("parameter", "D");
    symData = symData.addTTTsym("parameter", "L");
    symData = symData.addTTTsym("parameter", "fac");
    symData = symData.addTTTsym("parameter", "HTC");
    symData = symData.addTTTsym("parameter", "As");

    % State Variables
    symData = symData.addTTTsym("state", "P");
    symData = symData.addTTTsym("state", "h");
    symData = symData.addTTTsym("state", "Mdot");
    symData = symData.addTTTsym("state", "Tw");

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

    % options_h_out = struct("Handle", @R134a_Liquid_Enthalpy_Calculator, "Inputs", [P], "LinFlag", "true");
    % symData = symData.addTTTsym("extern", "h_out", options_h_out);

    options_Tr = struct("Handle", @R134a_Temperature_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tr", options_Tr);


    %% Define which symbolics are avaiable for neighbors for a given connection type
% options_connections.Syms =  {[P, h, Mdot]};
% options_connections.Names = {["Pressure","Enthalpy","Massflow"]};
% symData = symData.addOpenConnections(options_connections);

    upConnections(1).inputs = {P_in,h_in,[]};
upConnections(1).outputs = {P, h, Mdot};
upConnections(1).units = {"Pressure","Enthalpy","Massflow"};

downConnections(1).inputs = {[],h_out,Mdot_out};
downConnections(1).outputs = {P, h, Mdot};
downConnections(1).units = {"Pressure","Enthalpy","Massflow"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)
    %%

    beta = fac;
    g = 9.81; 
    Ac = 3.14159*D^2/4;
switch_P = 595000;
    switch_alpha = 1e-3;
alpha_wr = 3.484986132019255e+02*3;
    alpha_cw = 84.419228241637340*10;

    alpha_f = alpha_wr;
    alpha_2p = alpha_wr;
    alpha_wr = alpha_f*(1/(1+exp(switch_alpha*(P-switch_P)))) + alpha_2p*(1/(1+exp(-switch_alpha*(P-switch_P))));

    alpha_f = alpha_cw;
    alpha_2p = alpha_cw;
    alpha_cw = alpha_f*(1/(1+exp(switch_alpha*(P-switch_P)))) + alpha_2p*(1/(1+exp(-switch_alpha*(P-switch_P))));

 fr1 = 4.252452305817272e-07;
    % fr2 = 1.373827751023867e-07;

    fr = fr1;
    Tcond = 293;
    m = 1;
    Cp = 1000;

    Tw_dot = (1/(m*Cp))*(alpha_cw*As*(Tcond-Tw) - alpha_wr*As*(Tw-Tr));

    Qr = alpha_wr*As*(Tw-Tr);
    
    % Qr = HTC*As*(Tw-Tr);
    
    alg_eqs = []; 
    Vol = 0.00046172;

    I1 = d_h*(h*(Mdot-Mdot_out) + (SiLU(Mdot_out)*h-SiLU(Mdot)*h_in) + (SiLU(-Mdot)*h-SiLU(-Mdot_out)*h_out)) - (d_h*Qr) + (rho*(Mdot-Mdot_out));
    I2 = d_P*(h*(Mdot_out-Mdot) + (SiLU(Mdot)*h_in-SiLU(Mdot_out)*h) + (SiLU(-Mdot_out)*h_out-SiLU(-Mdot)*h)) + (d_P*Qr) + (Mdot-Mdot_out);
    I3 = ((d_P*rho) + d_h)*Vol*beta;
    I4 = ((d_P*rho) + d_h)*Vol*beta;

    P_dot = I1/I3;
    h_dot = I2/I4;

    
    
   Ac_in = (pi/4)*0.00635^2;
    Ac_m = (Ac_in+Ac)/2;

    % Friction Factor

    Ac_in = (pi/4)*0.00635^2;
    Ac_m = (Ac_in+Ac)/2;

    % Friction Factor

    fr1 = 3.147296566269340e-06;
    fr2 = 3.147296566269340e-06*0.24;

    fr = fr2*(1/(1+exp(switch_alpha*(rho-550)))) + fr1*(1/(1+exp(-switch_alpha*(rho-550))));
    %fr = fr1;
    % fric = fr;

    Mddot = ((P_in - P)*Ac_m)/(L*beta) + ((Mdot^2)/((rho_in)*Ac_in*L*beta))*SigM_scaled(Mdot) - ((Mdot_out^2)/((rho)*Ac*L*beta))*SigM_scaled(Mdot_out) - fr*((Mdot^2)/((rho)*(Ac_in^2)*D*beta))*SigM_scaled(Mdot);
% Mux state derivatives
    x_dot  = [P_dot,h_dot,Mddot,Tw_dot];

    % Set the equations in the component
        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();
end
