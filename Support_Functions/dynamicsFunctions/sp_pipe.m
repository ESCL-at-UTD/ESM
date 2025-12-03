function symData = sp_pipe(symData)
    %% Variable Declaration


    % Add parameter variables
    symData = addTTTsym(symData, "parameter", "D");
    symData = addTTTsym(symData, "parameter", "L");
    symData = addTTTsym(symData, "parameter", "t");
    symData = addTTTsym(symData, "parameter", "E");
    symData = addTTTsym(symData, "parameter", "v");
    symData = addTTTsym(symData, "parameter", "v");
    symData = addTTTsym(symData, "parameter", "E_fluid");

    % Add state variables
    symData = addTTTsym(symData, "state", "P");
    symData = addTTTsym(symData, "state", "T");

    % Add upstream variables
    symData = addTTTsym(symData, "upstream", "P_in", "Pressure");
    symData = symData.addTTTsym("upstream", "T_in","Temperature");

    % Add upstream variables
    symData = addTTTsym(symData, "upstream", "Mdot_down", "Mdot");

    % Add extern variables
    options_rho = struct("Handle", @JetA_rho, "Inputs", [P,T], "LinFlag", "true");
    symData = addTTTsym(symData, "extern", "rho", options_rho);


    %% Define which symbolics are avaiable for neighbors for a given connection type

    options_connections.Syms =  {[P, T]};
    options_connections.Names = {["Pressure","Temperature"]};
    symData = symData.addOpenConnections(options_connections);


    %% Massflow Rate Calculation
    % Constants and Conversions
    V       = L*pi*D^2/4;           % Volume

    % Calculate state derivatives
    T_dot = Mdot*(T_in-T)/(V*Rho);  % Pipe outlet temperature
    P_dot = (Mdot-Mdot_down)/(V*Rho*(1/E_fluid+D*(1-v/2)/(t*E)));   % Pipe outlet pressure

    % Mux state derivatives
    x_dot  = [P_dot,T_dot];


    %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();
end
