function symData = room(symData)

    %% Variable Declaration
   
    % Parameters
    symData = symData.addTTTsym("parameter", "C"); 
    symData = symData.addTTTsym("parameter", "htc_to_room");
    
    % State Variables
    symData = symData.addTTTsym("state", "T");

    % Upstream and Downstream Variables
    symData = symData.addTTTsym("upstream", "T_heater", "Temperature");

    options = struct("Handle", @amb_HTC, "Inputs", [T], "LinFlag", "true");
    symData = symData.addTTTsym("extern", "htc_amb", options);


     %% Define which symbolics are avaiable for neighbors for a given connection type
    options_connections = struct("Temperature", T);
    symData = symData.addOpenConnections(options_connections);


    %% Define Dynamics
    T_amb = 300;
    
    tdot = 1/C *( htc_amb*(T-T_amb) + htc_to_room*(T_heater-T));
   
    % Mux state derivatives
    x_dot  = [tdot];
    alg_eqs = [];

    % Set the equations in the component
        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();
end
