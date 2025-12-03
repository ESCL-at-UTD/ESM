function symData = heater_shell(symData)

    %% Variable Declaration
    % Input Variables
    symData = symData.addTTTsym("input", "Qin");

    % Parameters
    symData = symData.addTTTsym("parameter", "C"); 
    symData = symData.addTTTsym("parameter", "htc_to_room");
    
    % State Variables
    symData = symData.addTTTsym("state", "T");

    % Upstream and Downstream Variables
    symData = symData.addTTTsym("downstream", "T_room", "Temperature");


    options_connections = struct("Temperature", T);
    symData = symData.addOpenConnections(options_connections);

    options = struct("Handle", @eff, "Inputs", [T], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "eff_val", options);


    %% Define Dynamics
    
    T_dot = 1/C *(Qin*eff_val - htc_to_room*(T-T_room));

   
    % Mux state derivatives
    x_dot  = [T_dot];
    alg_eqs = [];

    % Set the equations in the component
        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();
end

