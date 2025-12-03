function symData = hx_wall(symData,nin,nout)

   %% Variable Declaration
    % Input Variables
    

    symData = symData.addTTTsym("parameter", "htc_A");
    symData = symData.addTTTsym("parameter", "htc_B");
    symData = symData.addTTTsym("parameter", "SA_B");
    symData = symData.addTTTsym("parameter", "SA_A");
    symData = symData.addTTTsym("parameter", "m");
    symData = symData.addTTTsym("parameter", "cp");


    % State Variables
    symData = symData.addTTTsym("state", "T");


    % Upstream and Downstream Variables
    symData = symData.addTTTsym("downstream", "T_inA");
    symData = symData.addTTTsym("downstream", "T_inB");

    %
      symData = symData.addTTTsym("alg", "Q_A");
      symData = symData.addTTTsym("alg", "Q_B");


     %% Define which symbolics are avaiable for neighbors for a given connection type

    downConnections(1).inputs = {[],T_inB};
    downConnections(1).outputs = {Q_A,[]};
    downConnections(1).units = {"Power","Temperature"};



    downConnections(2).inputs = {[],T_inA};
    downConnections(2).outputs = {Q_B,[]};
    downConnections(2).units = {"Power","Temperature"};

    upConnections(1).inputs = {};
    upConnections(1).outputs = {};
    upConnections(1).units = {};


    options.upConnections = upConnections;
    options.downConnections = downConnections;
    symData.addConnections(options)

    Q_A = htc_A*SA_A*(T_inA-T);
    Q_B = htc_B*SA_B*(T_inB-T);

    T_dot = 1/(m*cp)*(Q_A+Q_B);

    % Mux state derivatives
    x_dot  = [T_dot];
    alg_eqs = [Q_A,Q_B];

        %% Save Variable Info
    symData = symData.setEquations(x_dot, alg_eqs);
    symData.saveToFile();

end
