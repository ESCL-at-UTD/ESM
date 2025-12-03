function symData = sp_pump(symData)
    %% Variable Declaration
    % Inputs
    symData.addTTTsym("input", "V_in");
    symData.addTTTsym("input", "Omega");
    % Parameters
    symData.addTTTsym("parameter", "D");
    symData.addTTTsym("parameter", "L");
    symData.addTTTsym("parameter", "E");
    symData.addTTTsym("parameter", "Omega_max");
    symData.addTTTsym("parameter", "DP_max");
    symData.addTTTsym("parameter", "mdot_max");
    symData.addTTTsym("parameter", "alpha1");
    % States
    symData.addTTTsym("state", "P");
    symData.addTTTsym("state", "T");
    % Upstream
    symData.addTTTsym("upstream", "P_in", "Pressure");
    symData.addTTTsym("upstream", "T_in", "Temperature");
    % Downstream
    symData.addTTTsym("downstream", "Mdot_down", "Massflow");
    % Algebraic variables
    symData.addTTTsym("alg", "Mdot");
    symData.addTTTsym("alg", "I");
    symData.addTTTsym("alg", "eta");
    % External Functions
    opts_rho = struct("Handle", @jet_A_rho, "Inputs", [P,T], "LinFlag", true);
    symData.addTTTsym("extern", "rho", opts_rho);
    opts_cp  = struct("Handle", @jet_A_cp,  "Inputs", [P,T], "LinFlag", true);
    symData.addTTTsym("extern", "cp", opts_cp);
    %% Connection Types 
    upConnections(1).inputs = {P_in,T_in,};
    upConnections(1).outputs = {P,T,Mdot};
    upConnections(1).units = {"Pressure","Temperature","Massflow"};

    downConnections(1).inputs = {[],[],[Mdot_down]};
    downConnections(1).outputs = {P, T, Mdot};
    downConnections(1).units = {"Pressure","Temperature","Massflow"};

    options.upConnections = upConnections;
    options.downConnections = downConnections;
    symData.addConnections(options)
    %% Calculations
    Vol           = L*pi*D^2/4;       % Volume
    dP      = (P-P_in)/1000;             % Pressure difference [kPa]
    lambda  = Omega/Omega_max;      % Fraction of max shaft speed [-]
    DP_max_kpa = DP_max/1000;

    a       = -DP_max_kpa/(lambda*mdot_max^2);      % Pump map parameters
    c       = lambda*DP_max_kpa;                    % Pump map parameters
    Q       = alpha1*Omega;                       % Heat generation [kW]

    Mdot    = sqrt((dP-c)/a);                % Mass flow rate [kg/s]
    I       = 1000/V_in*(Mdot*dP/rho+Q);       % Inlet current [A]
    eta     = 1000*(Mdot*dP/rho)/(I*V_in);

    T_dot   = Mdot*(T_in-T)/(Vol*rho)+Q/(Vol*rho*cp/1000);   % Pump outlet temperature 
    P_dot   = (Mdot-Mdot_down)/(Vol*rho/E);     % Pump outlet pressure
     %% Save Variable Info
    x_dot  = [P_dot,T_dot];
    alg_eqs = [Mdot,I,eta];
    symData.setEquations(x_dot, alg_eqs);
end