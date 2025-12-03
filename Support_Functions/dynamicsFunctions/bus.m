function symData = bus(symData,Nin,Nout)
%% Variable Declaration
% Inputs
% Parameters
symData.addTTTsym("parameter", "Voltage");
% States
% Upstream
P_in = [];
P_out = [];
for i = 1:Nin
    symData = symData.addTTTsym("upstream", strcat(("P_in"),sprintf("_%i",i)));
    P_in = [P_in, symData.upstream.sym(end)];
end
% Downstream
for i = 1:Nout-1
    symData = symData.addTTTsym("downstream", strcat(("P_out"),sprintf("_%i",i)));
    P_out = [P_out, symData.downstream.sym(end)];
end
% Algebraic variables
symData.addTTTsym("alg", "P_to_bat");
% External Functions

%% Calculation

% sym null;

% options_connections.Syms =  {[Voltage,P_to_bat]};
% options_connections.Names = {["Voltage","Power"]};
% symData.addOpenConnections(options_connections)

% 
% upConnections(1).inputs = {[],T};
% upConnections(1).outputs = {Q,Tamb};
% upConnections(1).units = {"Power","Temperature"};
% 
% downConnections(1).inputs = {};
% downConnections(1).outputs = {};
% downConnections(1).units = {};




for i = 1:Nin
    % options_connections.Upstream.Syms{i} =  [Voltage,P_to_bat];
    % options_connections.Upstream.Names{i} = ["Voltage","Power"];

    upConnections(i).inputs = {[],P_in(i)};
    upConnections(i).outputs = {Voltage,P_to_bat};
    upConnections(i).units = {"Voltage","Power"};
end

for i = 1:Nout-1
    % 
    % options_connections.Downstream.Syms{i} =  [Voltage,P_to_bat];
    % options_connections.Downstream.Names{i} = ["Voltage","Power"];

    downConnections(i).inputs = {[],P_out(i)};
    downConnections(i).outputs = {Voltage,P_to_bat};
    downConnections(i).units = {"Voltage","Power"};


end


downConnections(Nout).inputs = {[],[]};
downConnections(Nout).outputs = {Voltage,P_to_bat};
downConnections(Nout).units = {"Voltage","Power"};

% options_connections.Downstream.Syms{Nout} =  [Voltage,P_to_bat];
% options_connections.Downstream.Names{Nout} = ["Voltage","Power"];
% 
% 
% symData.addOpenConnections(options_connections)

options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)


P_to_bat = sum(P_in) - sum(P_out);
%% Save Variable Info
x_dot  = [];
alg_eqs = [P_to_bat];
symData.setEquations(x_dot, alg_eqs);
end
