function symData = hx_evap_mv(symData)

   %% Variable Declaration
    % Input Variables
    symData = symData.addESMsym("input", "Qin");

    % Parameters
    symData = symData.addESMsym("parameter", "D");
    symData = symData.addESMsym("parameter", "L");
    symData = symData.addESMsym("parameter", "fac");
    symData = symData.addESMsym("parameter", "htc");
    symData = symData.addESMsym("parameter", "m");
    symData = symData.addESMsym("parameter", "Cp");
    symData = symData.addESMsym("parameter", "As");

    % State Variables
    symData = symData.addESMsym("state", "P");
    symData = symData.addESMsym("state", "h");
    symData = symData.addESMsym("state", "Mdot");
    symData = symData.addESMsym("state", "Tw");

    % Upstream and Downstream Variables
    symData = symData.addESMsym("upstream", "P_in");
    symData = symData.addESMsym("upstream", "h_in");

    symData = symData.addESMsym("downstream", "h_out");
    symData = symData.addESMsym("downstream", "Mdot_out");

    % Extern Variables with options
    options_rho = struct("Handle", @R134a_Density_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addESMsym("extern", "rho", options_rho);

    options_dP = struct("Handle", @R134a_Density_diff_P_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addESMsym("extern", "d_P", options_dP);

    options_dh = struct("Handle", @R134a_Density_diff_H_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addESMsym("extern", "d_h", options_dh);

    options_rho_in = struct("Handle", @R134a_Density_Calculator, "Inputs", [P_in,h_in], "LinFlag", "true");
    symData = symData.addESMsym("extern", "rho_in", options_rho_in);

    options_Tr = struct("Handle", @R134a_Temperature_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addESMsym("extern", "Tr", options_Tr);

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

    


    %% Massflow Rate Calculation
    g = 9.81; % Acceleration due to gravity (m/s^2)
    Ac = pi*D^2/4;

    Qr = htc.*As.*(Tw-Tr);
    Twdot = (1/(m*Cp))*(Qin-Qr);

    
    beta = fac;

    I3 = ((d_P*rho) + d_h)*0.0002047*fac;
    I4 = ((d_P*rho) + d_h)*0.0002047*fac;

    I1 = d_h*(h*(Mdot-Mdot_out) + (SigM(Mdot_out)*Mdot_out*h-SigM(Mdot)*Mdot*h_in) + (SigM(-Mdot)*-Mdot*h-SigM(-Mdot_out)*-Mdot_out*h_out)) - (d_h*Qr) + (rho*(Mdot-Mdot_out));
    I2 = d_P*(h*(Mdot_out-Mdot) + (SigM(Mdot)*Mdot*h_in-SigM(Mdot_out)*Mdot_out*h) + (SigM(-Mdot_out)*-Mdot_out*h_out-SigM(-Mdot)*-Mdot*h)) + (d_P*Qr) + (Mdot-Mdot_out);

    P_dot = I1/I3;
    h_dot = I2/I4;

    Ac_in = (pi/4)*0.00785^2;

    Mddot = (((P_in - P))*(Ac/(L*beta))) - ((Mdot^2)/((rho_in)*Ac_in*L*beta))*50*SigM_scaled(Mdot) + ((Mdot_out^2)/((rho)*Ac*L*beta))*SigM_scaled(Mdot_out);


    % Mux state derivatives
    x_dot  = [P_dot,h_dot,Mddot,Twdot];
    alg_eqs = [];

        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
     

end
