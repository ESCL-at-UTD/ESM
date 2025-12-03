function symData = seperator_mv2(symData)

    % Inputs
    % symData = symData.addTTTsym("input", "T_amb");
    
    % Parameters
    symData = symData.addTTTsym("parameter", "D");
    symData = symData.addTTTsym("parameter", "Dl");
    symData = symData.addTTTsym("parameter", "L_T");
    symData = symData.addTTTsym("parameter", "alpha_l");
    symData = symData.addTTTsym("parameter", "alpha_g");
    symData = symData.addTTTsym("parameter", "fac");
    beta = fac;
    
    % States
    symData = symData.addTTTsym("state", "P");
    symData = symData.addTTTsym("state", "L_l");
    symData = symData.addTTTsym("state", "Mdot");
    
    % Upstream Variables
    symData = symData.addTTTsym("upstream", "P_in");
    symData = symData.addTTTsym("upstream", "h_in");
    
    % Downstream Variables
    symData = symData.addTTTsym("downstream", "h_out");
    symData = symData.addTTTsym("downstream", "Mdot_out");
    
    % External Props
    options_h_l = struct("Handle", @R134a_Liquid_Enthalpy_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addTTTsym("extern", "h_l", options_h_l);

    options_h_g = struct("Handle", @R134a_Vapor_Enthalpy_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addTTTsym("extern", "h_g", options_h_g);

    options_rho_l = struct("Handle", @R134a_Liquid_Density_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho_l", options_rho_l);

    options_rho_g = struct("Handle", @R134a_Vapor_Density_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho_g", options_rho_g);

    options_rho_in = struct("Handle", @R134a_Density_Calculator, "Inputs", [P_in, h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho_in", options_rho_in);

    options_d_Pg = struct("Handle", @R134a_Density_diff_P_Calculator_vapor, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_Pg", options_d_Pg);

    options_d_hg = struct("Handle", @R134a_Density_diff_H_Calculator_vapor, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_hg", options_d_hg);

    options_d_Pl = struct("Handle", @R134a_Density_diff_P_Calculator_liquid, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_Pl", options_d_Pl);

    options_d_hl = struct("Handle", @R134a_Density_diff_H_Calculator_liquid, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_hl", options_d_hl);

    options_dh_l = struct("Handle", @R134a_Liquid_Enthalpy_Derivative_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addTTTsym("extern", "dh_l", options_dh_l);

    options_dh_g = struct("Handle", @R134a_Vapor_Enthalpy_Derivative_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addTTTsym("extern", "dh_g", options_dh_g);

    options_Tsat_l = struct("Handle", @R134a_Temp_Calc_liquid, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tsat_l", options_Tsat_l);

    options_Tsat_g = struct("Handle", @R134a_Temp_Calc_vapor, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tsat_g", options_Tsat_g);

    options_R134a_Quality = struct("Handle", @R134a_quality, "Inputs", [P_in,h_in], "LinFlag", "false");
    symData = symData.addTTTsym("extern", "R134a_Quality", options_R134a_Quality);


     %% Define which symbolics are avaiable for neighbors for a given connection type
% options_connections.Syms =  {[P, h_l, Mdot]};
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

    %%
beta = fac;






   
    
    % Constants
    g = 9.81;
    Acl = (pi/4)*Dl^2;

    Ac = ((pi/4)*D^2);
    T_amb = 293;

    % Parameters
    % h_l = R134a_Liquid_Enthalpy_Calculator(P);
    % h_g = R134a_Vapor_Enthalpy_Calculator(P);
    
    % Q_lin = max(0,min(1,(1-((h_in-h_l)/(h_g-h_l)))));

    % [rho_l, d_Pl, d_hl] = densityFunc(P,h_l);
    % [rho_g, d_Pg, d_hg] = densityFunc(P,h_g);
    % [rho_in, d_P, d_h] = densityFunc(P_in,h_in);


    % Mass_l = rho_l*Ac*L_l;
    % Mass_g = rho_g*Ac*(L_T-L_l);


    % dh_l = R134a_Liquid_Enthalpy_Derivative_Calculator(P);
    % dh_g = R134a_Vapor_Enthalpy_Derivative_Calculator(P);
    % 
    % Tsat_l = R134a_Temperature_Calculator(P,h_l);
    % Tsat_g = R134a_Temperature_Calculator(P,h_g);
    T_sat = ((Tsat_g+Tsat_l)/2);
Q_lin = R134a_Quality;
    % Total 
    Mdot_l = Mdot*Q_lin;
    Mdot_g = Mdot*abs(1-Q_lin);

    % Pressure - Enthalpy Calc

    % alpha_l = 1000;
    % alpha_g = 0;

    % Switching Parameters
    switch_P = 595000;
    switch_alpha = 1e-4;

    alpha_f = alpha_l;
    alpha_2p = alpha_l;
    alpha_l = alpha_f*(1/(1+exp(switch_alpha*(P-switch_P)))) + alpha_2p*(1/(1+exp(-switch_alpha*(P-switch_P))));

    Q_evap = (alpha_l*(pi*D*L_l)*(T_sat-T_amb));
    Q_cond = (alpha_g*(pi*D*(L_T-L_l))*(T_sat-T_amb));

    
    I11 = Ac*L_l*(d_Pl+(d_hl*dh_l));
    I12 = Ac*rho_l;
    I13 = 1;
    I14 = -1;
    I15 = 0;
    I16 = 0;

    I21 = Ac*(L_T-L_l)*(d_Pg+(d_hg*dh_g));
    I22 = -Ac*rho_g;
    I23 = -1;
    I24 = 1;
    I25 = 0;
    I26 = 0;

    I31 = Ac*L_l*(((d_Pl+(d_hl*dh_l))*h_l) + (rho_l*dh_l) - 1);
    I32 = Ac*((rho_l*h_l)-P);
    I33 = h_l;
    I34 = 0;
    I35 = 0;
    I36 = -1;

    I41 = Ac*(L_T-L_l)*(((d_Pg+(d_hg*dh_g))*h_g) + (rho_g*dh_g) - 1);
    I42 = -Ac*((rho_g*h_g)-P);
    I43 = 0;
    I44 = h_g;
    I45 = -1;
    I46 = 0;

    I51 = 0;
    I52 = 0;
    I53 = h_l;
    I54 = 0;
    I55 = -1;
    I56 = 0;

    I61 = 0;
    I62 = 0;
    I63 = 0;
    I64 = h_g;
    I65 = 0;
    I66 = -1;

    K1 = [I11 I12 I13 I14 I15 I16; I21 I22 I23 I24 I25 I26; I31 I32 I33 I34 I35 I36; I41 I42 I43 I44 I45 I46; I51 I52 I53 I54 I55 I56; I61 I62 I63 I64 I65 I66];
    K2 = [(Mdot_l - Mdot_out); Mdot_g; ((SiLU(Mdot_l)*h_in) - (SiLU(Mdot_out)*h_l)) - ((SiLU(-Mdot_l)*h_l) - (SiLU(-Mdot_out)*h_out)); ((SiLU(Mdot_g)*h_in)) - ((SiLU(-Mdot_g)*h_g)); Q_evap; Q_cond];

    x = K1\K2;

    P_dot = x(1)/beta;
    L_dot = x(2)/beta;
    % Mdot_evap = x(3);
    % Mdot_cond = x(4);
    % Mdot_h_evap = x(5);
    % Mdot_h_cond = x(6);
    % 
    % h_evap = Mdot_h_evap/Mdot_evap;
    % h_cond = Mdot_h_cond/Mdot_cond;
    % 
    % % Mass-flow Rate
    % 
    % [rho_in, ~, ~] = densityFunc(P_in,h_in);
    % %[rho_out, ~, ~] = densityFunc(P_out,h_out);

    Ac_in = (pi/4)*0.0127^2;
    Ac_m = (Ac_in+Acl)/2;


    % Friction Factor

    fr1 = 1.974383288139561e-06;
    % fr2 = 4.791912890017046e-07;

    fr = fr1;

    Mddot = ((P_in - P)*Ac_m)/(L_T*beta) + ((Mdot^2)/((rho_in)*Ac_in*L_T*beta))*SigM_scaled(Mdot) - ((Mdot_out^2)/((rho_l)*Acl*L_T*beta))*SigM_scaled(Mdot_out) - fr*((Mdot^2)/((rho_l)*(Ac_in^2)*Dl*beta))*SigM_scaled(Mdot);

    % Mux state derivatives
    x_dot  = [P_dot,L_dot,Mddot];

%%

    %  fr1 = 1.974383288139561e-06;
    % fr2 = 4.791912890017046e-07;
    % T_amb = 293;
    % fr = fr1;
    % g = 9.81;
    % Dl = 0.0127;
    % Lin = 2.78;
    % Acl = (pi/4)*Dl^2;
    % Ac = (pi/4)*D^2;
    % 
    % Q_lin = R134a_Quality;
    % 
    % T_sat = ((Tsat_g+Tsat_l)/2);
    % 
    % Mdot_l = Mdot*Q_lin;
    % Mdot_g = Mdot*abs(1-Q_lin);
    % 
    %  alpha_l = 1000;
    % alpha_g = 0;
    % 
    % % Switching Parameters
    % switch_P = 595000;
    % switch_alpha = 1e-4;
    % 
    % alpha_f = alpha_l;
    % alpha_2p = alpha_l;
    % alpha_l = alpha_f*(1/(1+exp(switch_alpha*(P-switch_P)))) + alpha_2p*(1/(1+exp(-switch_alpha*(P-switch_P))));
    % 
    % Q_evap = (alpha_l*(pi*D*L_l)*(T_sat-T_amb));
    % Q_cond = (alpha_g*(pi*D*(L_T-L_l))*(T_sat-T_amb));
    % 
    % 
    % I11 = Ac*L_l*(d_Pl+(d_hl*dh_l));
    % I12 = Ac*rho_l;
    % I13 = 1;
    % I14 = -1;
    % I15 = 0;
    % I16 = 0;
    % 
    % I21 = Ac*(L_T-L_l)*(d_Pg+(d_hg*dh_g));
    % I22 = -Ac*rho_g;
    % I23 = -1;
    % I24 = 1;
    % I25 = 0;
    % I26 = 0;
    % 
    % I31 = Ac*L_l*(((d_Pl+(d_hl*dh_l))*h_l) + (rho_l*dh_l) - 1);
    % I32 = Ac*((rho_l*h_l)-P);
    % I33 = h_l;
    % I34 = 0;
    % I35 = 0;
    % I36 = -1;
    % 
    % I41 = Ac*(L_T-L_l)*(((d_Pg+(d_hg*dh_g))*h_g) + (rho_g*dh_g) - 1);
    % I42 = -Ac*((rho_g*h_g)-P);
    % I43 = 0;
    % I44 = h_g;
    % I45 = -1;
    % I46 = 0;
    % 
    % I51 = 0;
    % I52 = 0;
    % I53 = h_l;
    % I54 = 0;
    % I55 = -1;
    % I56 = 0;
    % 
    % I61 = 0;
    % I62 = 0;
    % I63 = 0;
    % I64 = h_g;
    % I65 = 0;
    % I66 = -1;
    % 
    % K1 = [I11 I12 I13 I14 I15 I16; I21 I22 I23 I24 I25 I26; I31 I32 I33 I34 I35 I36; I41 I42 I43 I44 I45 I46; I51 I52 I53 I54 I55 I56; I61 I62 I63 I64 I65 I66];
    % K2 = [(Mdot_l - Mdot_out); Mdot_g; ((SigM(Mdot_l)*Mdot_l*h_in) - (SigM(Mdot_out)*Mdot_out*h_l)) - ((SigM(-Mdot_l)*-Mdot_l*h_l) - (SigM(-Mdot_out)*-Mdot_out*h_out)); ((SigM(Mdot_g)*Mdot_g*h_in)) - ((SigM(-Mdot_g)*-Mdot_g*h_g)); Q_evap; Q_cond];
    % 
    % x = K1\K2;
    % 
    % P_dot = x(1)/beta;
    % L_dot = x(2)/beta;
    % 
    % % Mass-flow Rate
    % 
    % Ac_in = (pi/4)*0.0127^2;
    % Ac_m = (Ac_in+Acl)/2;
    % 
    % 
    % % Friction Factor
    % 
    % fr1 = 1.974383288139561e-06;
    % fr2 = 4.791912890017046e-07;
    % 
    % fr = fr1;
    % 
    % Mddot = ((P_in - P)*Ac_m)/(Lin*beta) + ((Mdot^2)/((rho_in)*Ac_in*Lin*beta))*SigM_scaled(Mdot) - ((Mdot_out^2)/((rho_l)*Acl*Lin*beta))*SigM_scaled(Mdot_out) - fr*((Mdot^2)/((rho_l)*(Ac_in^2)*Dl*beta))*SigM_scaled(Mdot);
    % 
    % 
    % % Mux state derivatives
    % x_dot  = [P_dot,L_dot,Mddot];
    
    alg_eqs = [];
    
    %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();

end
