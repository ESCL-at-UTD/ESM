clear
%% Local vars
t_amb = 290; 
%% Define any connection types for your system
connectionType = "R134a_with_momentum";
connectionA = ConnectionTypeDef(connectionType,["Pressure";"Enthalpy";"Massflow"]);

%% Define components to be used in a system

Pump = ESM("Pump", @pump_mv, ...
    [699439.647542039, 232843.227234213, 0.0397924217631816], ...
    ["Pa", "J/kg", "kg/s"], ...
    [0.00785, 1, 1, -0.051030168057879, 8.156163462366715e-05, 0.045524660564495], ...
    ["V", "J/s"], ...
    ["Separator"], ...
    [connectionA], ...
    ["Evap1"],...
    [connectionA]);


Evap1 = ESM("Evap1", @hx_evap_mv, ...
    [642028.879332288, 235448.977305022, 0.0397924217631824, 295], ...
    ["Pa", "J/kg", "kg/s", "deg K"], ...
    [0.00635, 1, 1, 1000, 0.5, 900, 0.0222], ...
    ["J/s"], ...
    ["Pump"],...
    [connectionA],...
    ["Condenser"],...
    [connectionA]);

Condenser = ESM("Condenser", @hx_cond_mv, ...
    [639606.686358701, 233004.279592917, 0.0397924217631858], ...
    ["Pa", "J/kg", "kg/s"], ...
    [0.0127, 2, 1, 500, 0.5235], ...
    ["deg K"], ...
    ["Evap1"], ...
    [connectionA],...
    ["Separator"],...
    [connectionA]);

Separator = ESM("Separator", @seperator_mv, ...
    [639606.44627342, 1.0406174829023381, 0.0397924217631909], ...
    ["Pa", "m", "kg/s"], ...
    [0.0127, 2, 1, 500, 0.5235], ...
    ["deg K"], ...
    ["Condenser"], ...
    [connectionA],...
    ["Pump"],...
    [connectionA]);



%% Buidling a system model
% add components 
systemC = ESM();
systemC = systemC.addComponent(Pump);
systemC = systemC.addComponent(Evap1);
systemC = systemC.addComponent(Condenser);
systemC = systemC.addComponent(Separator);

% link components
systemC = systemC.concatenate();
systemC = systemC.simplify();
systemC.buildFunctionWrapper();


%% Run a MATLAB simulation

clc
nl_struct.tstart = 0;
nl_struct.tend = 50;
nl_struct.dt = 0.001;
nl_struct.x_init = systemC.state.init.';
nl_struct.params = systemC.params;
nl_struct.indicies = systemC.simData.indicies;
nl_struct.extern_update_rate = 10;
nl_struct.num_inputs = length(systemC.input.units);


nl_struct.ESM_name = "systemC";
nl_struct.xdotFcn = @systemC_xdot_func;
nl_struct.algFcn = @systemC_alg_func;
nl_struct.alg_length = length(systemC.algOriginal);
nl_struct.funcHandles = systemC.simData.extern_functions;


nl_struct.extern_functions_length = length(systemC.simData.extern_functions);

nlsim = nonlinSim(nl_struct);


u = zeros(5,nl_struct.tend/nl_struct.dt);

u(1,:) = 3;
u(2,:) = 0;
u(3,:) = 100;
u(4,:)=  t_amb;
u(5,:)=  t_amb;


nlsim = nlsim.simOpenLoop(u, 'ode1', odeset('RelTol',1e-6,'AbsTol',1e-8));

nlsim.plot();


%% Getting started in simulink

modelName = 'p2p_4_comp';

% Check if the model is already loaded, and if not, create a new system
if ~bdIsLoaded(modelName)
    new_system(modelName);  % Create a new empty system
end

% Open the model
open_system(modelName);


%% Workflow A: Connections already defined in matlab
systemC.createESMSImulinkModel('p2p_4_comp');

%% Workflow B: Manual Connections in simulink

individual_matlabfuncs(Pump);
individual_matlabfuncs(Evap1);
individual_matlabfuncs(Condenser);
individual_matlabfuncs(Separator);


createESMsimblock(modelName, Pump);
createESMsimblock(modelName, Evap1);
createESMsimblock(modelName, Condenser);
createESMsimblock(modelName, Separator);

% Once you add connection and save your simulink file, you can update the
% object in matlab
systemC.readSimulinkConnections('p2p_4_comp');


