function symData = twoP_1P_hx(symData) %Update construction to not need ninand nout

    %% Variable Declaration
    % Input Variables

    % Parameters
    symData = symData.addTTTsym("parameter", "D1");
    symData = symData.addTTTsym("parameter", "L1");

    symData = symData.addTTTsym("parameter", "D2");
    symData = symData.addTTTsym("parameter", "L2");

    symData = symData.addTTTsym("parameter", "fac");
    symData = symData.addTTTsym("parameter", "HTC");

    symData = symData.addTTTsym("parameter", "As");

    % State Variables
    symData = symData.addTTTsym("state", "P1");
    symData = symData.addTTTsym("state", "h1");
    symData = symData.addTTTsym("state", "Mdot1");

    symData = symData.addTTTsym("state", "P2");
    symData = symData.addTTTsym("state", "h2");
    symData = symData.addTTTsym("state", "Mdot2");

    % Upstream and Downstream Variables
    symData = symData.addTTTsym("upstream", "P_in1","Pressure");
    symData = symData.addTTTsym("upstream", "h_in1","Enthalpy");

    symData = symData.addTTTsym("upstream", "P_in2","Pressure");
    symData = symData.addTTTsym("upstream", "h_in2","Enthalpy");

    symData = symData.addTTTsym("downstream", "Mdot_out1","Massflow");
    symData = symData.addTTTsym("downstream", "h_out1","Enthalpy");

    symData = symData.addTTTsym("downstream", "Mdot_out2","Massflow");
    symData = symData.addTTTsym("downstream", "h_out2","Enthalpy");

    % Extern Variables with options
    options_rho = struct("Handle", @R134a_Density_Calculator, "Inputs", [P1,h1], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho1", options_rho);

    options_dP = struct("Handle", @R134a_Density_diff_P_Calculator, "Inputs", [P1,h1], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_P1", options_dP);

    options_dh = struct("Handle", @R134a_Density_diff_H_Calculator, "Inputs", [P1,h1], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_h1", options_dh);

    options_rho_in = struct("Handle", @R134a_Density_Calculator, "Inputs", [P_in1,h_in1], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho_in1", options_rho_in);

    options_Tr = struct("Handle", @R134a_Temperature_Calculator, "Inputs", [P1,h1], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tr1", options_Tr);

    options_Tr = struct("Handle", @R134a_Temperature_Calculator, "Inputs", [P_in1,h_in1], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tr1_in", options_Tr);

    options_rho = struct("Handle", @H20_Density_Calculator, "Inputs", [P2,h2], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho2", options_rho);

    options_dP = struct("Handle", @H20_Density_diff_P_Calculator, "Inputs", [P2,h2], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_P2", options_dP);

    options_dh = struct("Handle", @H20_Density_diff_H_Calculator, "Inputs", [P2,h2], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "d_h2", options_dh);

    options_rho_in = struct("Handle", @H20_Density_Calculator, "Inputs", [P_in2,h_in2], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "rho_in2", options_rho_in);

    options_Tr = struct("Handle", @H20_Temperature_Calculator, "Inputs", [P2,h2], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tr2", options_Tr);

    options_Tr = struct("Handle", @H20_Temperature_Calculator, "Inputs", [P_in2,h_in2], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "Tr2_in", options_Tr);


    %% Define which symbolics are avaiable for neighbors for a given connection type
    options_connections.Syms =  {[P1, h1, Mdot1],[P2, h2, Mdot2]};
    options_connections.Names = {["Pressure","Enthalpy","Massflow"],["Pressure","Enthalpy","Massflow"]};
    symData = symData.addOpenConnections(options_connections);
    %%

    beta = fac;
    g = 9.81; 
    Ac1 = 3.14159*D1^2/4;
    Ac2 = 3.14159*D2^2/4;

    delT_lm = ((Tr1_in-Tr2_in)-(Tr1-Tr2))/log((Tr1_in-Tr2_in)/(Tr1-Tr2));
    
    Q = HTC*As*delT_lm;
    
    alg_eqs = []; 


    I1 = d_h1*(h1*(Mdot1-Mdot_out1) + (SigM(Mdot_out1)*Mdot_out1*h1-SigM(Mdot1)*Mdot1*h_in1) + (SigM(-Mdot1)*-Mdot1*h1-SigM(-Mdot_out1)*-Mdot_out1*h_out1)) + (d_h1*Q) + (rho1*(Mdot1-Mdot_out1));
    I2 = d_P1*(h1*(Mdot_out1-Mdot1) + (SigM(Mdot1)*Mdot1*h_in1-SigM(Mdot_out1)*Mdot_out1*h1) + (SigM(-Mdot_out1)*-Mdot_out1*h_out1-SigM(-Mdot1)*-Mdot1*h1)) - (d_P1*Q) + (Mdot1-Mdot_out1);
    I3 = ((d_P1*rho1) + d_h1)*0.00046172*fac;
    I4 = ((d_P1*rho1) + d_h1)*0.00046172*fac;

    P_dot1 = I1/I3;
    h_dot1 = I2/I4;
    
    
    Ac_in = (pi/4)*0.00635^2;
    Mddot1 = (((P_in1 - P1))*(Ac1/(L1*beta))) - ((Mdot1^2)/((rho_in1)*Ac_in*L1*beta))*5*SigM_scaled(Mdot1) + ((Mdot_out1^2)/((rho1)*Ac1*L1*beta))*SigM_scaled(Mdot_out1);
   
    % 
    % I1 = d_h2*(h2*(Mdot2-Mdot_out2) + (SigM(Mdot_out2)*Mdot_out2*h2-SigM(Mdot2)*Mdot2*h_in2) + (SigM(-Mdot2)*-Mdot2*h2-SigM(-Mdot_out2)*-Mdot_out2*h_out2)) - (d_h2*Q) + (rho2*(Mdot2-Mdot_out2));
    % I2 = d_P2*(h2*(Mdot_out2-Mdot2) + (SigM(Mdot2)*Mdot2*h_in2-SigM(Mdot_out2)*Mdot_out2*h2) + (SigM(-Mdot_out2)*-Mdot_out2*h_out2-SigM(-Mdot2)*-Mdot2*h2)) + (d_P2*Q) + (Mdot2-Mdot_out2);
    % I3 = ((d_P2*rho2) + d_h2)*0.00046172*fac;
    % I4 = ((d_P2*rho2) + d_h2)*0.00046172*fac;
    % 
    % P_dot2 = I1/I3;
    % h_dot2 = I2/I4;
    % 
    % 
    % Ac_in = (pi/4)*0.00635^2;
    % Mddot2 = (((P_in2 - P2))*(Ac2/(L2*beta))) - ((Mdot2^2)/((rho_in2)*Ac_in*L2*beta))*5*SigM_scaled(Mdot2) + ((Mdot_out2^2)/((rho2)*Ac2*L2*beta))*SigM_scaled(Mdot_out2);
    
    % Mux state derivatives
    
    x_dot  = [P_dot1,h_dot1,Mddot1,P_dot,T_dot];
    alg_eqs = [Mdot];

    % Set the equations in the component
        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();
end
