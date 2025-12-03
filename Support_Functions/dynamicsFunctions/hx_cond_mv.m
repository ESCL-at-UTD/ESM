function symData = hx_cond_mv(symData)

    %% Variable Declaration
    % Input Variables
    symData = symData.addESMsym("input", "Tw");

    % Parameters
    symData = symData.addESMsym("parameter", "D");
    symData = symData.addESMsym("parameter", "L");
    symData = symData.addESMsym("parameter", "fac");
    symData = symData.addESMsym("parameter", "HTC");
    symData = symData.addESMsym("parameter", "As");

    % State Variables
    symData = symData.addESMsym("state", "P");
    symData = symData.addESMsym("state", "h");
    symData = symData.addESMsym("state", "Mdot");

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

    % options_h_out = struct("Handle", @R134a_Liquid_Enthalpy_Calculator, "Inputs", [P], "LinFlag", "true");
    % symData = symData.addESMsym("extern", "h_out", options_h_out);

    options_Tr = struct("Handle", @R134a_Temperature_Calculator, "Inputs", [P,h], "LinFlag", "true");
    symData = symData.addESMsym("extern", "Tr", options_Tr);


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
    
    Qr = HTC*As*(Tw-Tr);
    
    alg_eqs = []; 


    I1 = d_h*(h*(Mdot-Mdot_out) + (SigM(Mdot_out)*Mdot_out*h-SigM(Mdot)*Mdot*h_in) + (SigM(-Mdot)*-Mdot*h-SigM(-Mdot_out)*-Mdot_out*h_out)) - (d_h*Qr) + (rho*(Mdot-Mdot_out));
        I2 = d_P*(h*(Mdot_out-Mdot) + (SigM(Mdot)*Mdot*h_in-SigM(Mdot_out)*Mdot_out*h) + (SigM(-Mdot_out)*-Mdot_out*h_out-SigM(-Mdot)*-Mdot*h)) + (d_P*Qr) + (Mdot-Mdot_out);
    I3 = ((d_P*rho) + d_h)*0.00046172*fac;
    I4 = ((d_P*rho) + d_h)*0.00046172*fac;

    P_dot = I1/I3;
    h_dot = I2/I4;
    
    
    Ac_in = (pi/4)*0.00635^2;
    Mddot = (((P_in - P))*(Ac/(L*beta))) - ((Mdot^2)/((rho_in)*Ac_in*L*beta))*5*SigM_scaled(Mdot) + ((Mdot_out^2)/((rho)*Ac*L*beta))*SigM_scaled(Mdot_out);
    
    % Mux state derivatives
    x_dot  = [P_dot,h_dot,Mddot];

    % Set the equations in the component
        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
     
end
