function symData = seperator_mv(symData)

    % Inputs
    symData = symData.addESMsym("input", "T_amb");
    % T_amb = 293;
    
    % Parameters
    symData = symData.addESMsym("parameter", "D");
    symData = symData.addESMsym("parameter", "L_T");
    symData = symData.addESMsym("parameter", "alpha_l");
    symData = symData.addESMsym("parameter", "alpha_g");
    symData = symData.addESMsym("parameter", "fac");
    beta = fac;
    
    % States
    symData = symData.addESMsym("state", "P");
    symData = symData.addESMsym("state", "L_l");
    symData = symData.addESMsym("state", "Mdot");
    
    % Upstream Variables
    symData = symData.addESMsym("upstream", "P_in");
    symData = symData.addESMsym("upstream", "h_in");
    
    % Downstream Variables
    symData = symData.addESMsym("downstream", "h_out");
    symData = symData.addESMsym("downstream", "Mdot_out");
    
    % External Props
    options_h_l = struct("Handle", @R134a_Liquid_Enthalpy_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addESMsym("extern", "h_l", options_h_l);

    options_h_g = struct("Handle", @R134a_Vapor_Enthalpy_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addESMsym("extern", "h_g", options_h_g);

    options_rho_l = struct("Handle", @R134a_Liquid_Density_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addESMsym("extern", "rho_l", options_rho_l);

    options_rho_g = struct("Handle", @R134a_Vapor_Density_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addESMsym("extern", "rho_g", options_rho_g);

    options_rho_in = struct("Handle", @R134a_Density_Calculator, "Inputs", [P_in, h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "rho_in", options_rho_in);

    options_d_Pg = struct("Handle", @R134a_Density_diff_P_Calculator_vapor, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "d_Pg", options_d_Pg);

    options_d_hg = struct("Handle", @R134a_Density_diff_H_Calculator_vapor, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "d_hg", options_d_hg);

    options_d_Pl = struct("Handle", @R134a_Density_diff_P_Calculator_liquid, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "d_Pl", options_d_Pl);

    options_d_hl = struct("Handle", @R134a_Density_diff_H_Calculator_liquid, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "d_hl", options_d_hl);

    options_dh_l = struct("Handle", @R134a_Liquid_Enthalpy_Derivative_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addESMsym("extern", "dh_l", options_dh_l);

    options_dh_g = struct("Handle", @R134a_Vapor_Enthalpy_Derivative_Calculator, "Inputs", P, "LinFlag", "true");
    symData = symData.addESMsym("extern", "dh_g", options_dh_g);

    options_Tsat_l = struct("Handle", @R134a_Temp_Calc_liquid, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "Tsat_l", options_Tsat_l);

    options_Tsat_g = struct("Handle", @R134a_Temp_Calc_vapor, "Inputs", [P,h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "Tsat_g", options_Tsat_g);

    options_R134a_Quality = struct("Handle", @R134a_quality, "Inputs", [P_in,h_in], "LinFlag", "false");
    symData = symData.addESMsym("extern", "R134a_Quality", options_R134a_Quality);


     %% Define which symbolics are avaiable for neighbors for a given connection type
% options_connections.Syms =  {[P, h_l, Mdot]};
% options_connections.Names = {["Pressure","Enthalpy","Massflow"]};
% symData = symData.addOpenConnections(options_connections);
% 
 upConnections(1).inputs = {P_in,h_in,[]};
upConnections(1).outputs = {P, h_l, Mdot};
upConnections(1).units = {"Pressure","Enthalpy","Massflow"};

downConnections(1).inputs = {[],h_out,Mdot_out};
downConnections(1).outputs = {P, h_l, Mdot};
downConnections(1).units = {"Pressure","Enthalpy","Massflow"};

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

    %%

    
    g = 9.81;
    Dl = 0.0127;
    Lin = 2.78;
    Acl = (pi/4)*Dl^2;
    Ac = (pi/4)*D^2;
    
    Q_lin = R134a_Quality;
    
    T_sat = ((Tsat_g+Tsat_l)/2);
    
    Mdot_l = Mdot*Q_lin;
    Mdot_g = Mdot*abs(1-Q_lin);
    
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
    K2 = [(Mdot_l - Mdot_out); Mdot_g; ((SigM(Mdot_l)*Mdot_l*h_in) - (SigM(Mdot_out)*Mdot_out*h_l)) - ((SigM(-Mdot_l)*-Mdot_l*h_l) - (SigM(-Mdot_out)*-Mdot_out*h_out)); ((SigM(Mdot_g)*Mdot_g*h_in)) - ((SigM(-Mdot_g)*-Mdot_g*h_g)); Q_evap; Q_cond];
    
    x = K1\K2;
    
    P_dot = x(1)/beta;
    L_dot = x(2)/beta;
    
    % Mass-flow Rate
    
    Ac_in = (pi/4)*0.0127^2;
    
    Mddot = (((P_in - P))*(Acl/(Lin*beta))) - ((Mdot^2)/((rho_in)*Ac_in*Lin*beta))*SigM_scaled(Mdot) + ((Mdot_out^2)/((rho_l)*Acl*Lin*beta))*SigM_scaled(Mdot_out);
    
    % Mux state derivatives
    x_dot  = [P_dot,L_dot,Mddot];
    
    alg_eqs = [];
    
    %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
     

end
