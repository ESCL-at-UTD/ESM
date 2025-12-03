function symData = split_junc(symData,Nin,Nout)

%% Variable Declaration
symData = symData.addTTTsym("input", "Qin");


% Parameters
symData = symData.addTTTsym("parameter", "D");
symData = symData.addTTTsym("parameter", "L");
symData = symData.addTTTsym("parameter", "fac");


% State Variables
symData = symData.addTTTsym("state", "P");
symData = symData.addTTTsym("state", "h");

symNamesStates = [];
for i = 1:Nin
    symNamesStates = [symNamesStates, strcat(("Mdot"),sprintf("_%i",i))];
    symData = symData.addTTTsym("state", symNamesStates(i));
end






    




P_in = [];
h_in = [];
for i = 1:Nin


    symData = symData.addTTTsym("upstream", strcat(("P_in"),sprintf("_%i",i)),"Pressure");

    %returns a symbolic scalar with the name P_in_(i)

    symData = symData.addTTTsym("upstream", strcat(("h_in"),sprintf("_%i",i)),"Enthalpy");
    %returns a symbolic scalar with the name h_in_(i)
    P_in = [P_in, symData.upstream.sym(2*i-1)];
    h_in = [h_in, symData.upstream.sym(2*i)];


end




for i = 1:Nout
    symData = symData.addTTTsym("downstream", strcat(("h_out"),sprintf("_%i",i)),"Enthalpy");
    %returns a symbolic scalar with the name h_out_(i)
    symData = symData.addTTTsym("downstream", strcat(("Mdot_out"),sprintf("_%i",i)),"Massflow");

   
    %returns a symbolic scalar with the name Mdot_out_(i)
end


% Extern Variables with options
options_rho = struct("Handle", @R134a_Density_Calculator, "Inputs", [P,h], "LinFlag", "true");
symData = symData.addTTTsym("extern", "rho", options_rho);

options_dP = struct("Handle", @R134a_Density_diff_P_Calculator, "Inputs", [P,h], "LinFlag", "true");
symData = symData.addTTTsym("extern", "d_P", options_dP);

options_dh = struct("Handle", @R134a_Density_diff_H_Calculator, "Inputs", [P,h], "LinFlag", "true");
symData = symData.addTTTsym("extern", "d_h", options_dh);

for i = 1:Nin
    options_rho_in = struct("Handle", @R134a_Density_Calculator, "Inputs", [P_in(i),h_in(i)], "LinFlag", "true");
    symData = symData.addTTTsym("extern", strcat(("rho_in"),sprintf("_%i",i)), options_rho_in);
    %returns a symbolic scalar with the name rho_in_(i)
end

% 3 =b = mod(23,5)

%% Massflow Rate Calculation
g = 9.81; % Acceleration due to gravity (m/s^2)
Ac = pi*D^2/4;

rho_in = [];
Mdot = [];

for i = 1:Nin
    % P_in = [P_in, symData.upstream.sym(2*i-1)];
    % h_in = [h_in, symData.upstream.sym(2*i)];
    rho_in = [rho_in, symData.extern.sym(3+i)];
    Mdot = [Mdot, symData.state.sym(2+i)];
end


h_out = [];
Mdot_out = [];

for i = 1:Nout
    h_out = [h_out, symData.downstream.sym(2*i-1)];
    Mdot_out = [Mdot_out, symData.downstream.sym(2*i)];

end


for i = 1:Nout
   

    downConnections(i).inputs = {[],h_out(i),Mdot_out(i)};
    downConnections(i).outputs = {P, h, []};
    downConnections(i).units = {"Pressure","Enthalpy","Massflow"};
    %returns a symbolic scalar with the name Mdot_out_(i)
end
for i = 1:Nin


    upConnections(i).inputs = {P_in(i),h_in(i),[]};
    upConnections(i).outputs = {[], h,  Mdot(i)};
    upConnections(i).units = {"Pressure","Enthalpy","Massflow"};

end

%% Define which symbolics are avaiable for neighbors for a given connection type

% 
% options_connections.Syms = cell(1, Nin);
% options_connections.Names = cell(1, Nin);
% 
% for i = 1:Nin
%     options_connections.Syms{i} = [P, h, Mdot(i)];
%     options_connections.Names{i} = ["Pressure", "Enthalpy", "Massflow"];
% end



options.upConnections = upConnections;
options.downConnections = downConnections;
symData.addConnections(options)

% symData = symData.addOpenConnections(options_connections);
beta = fac;

% I3 = ((d_P*rho) + d_h)*0.0002047*fac;
% I4 = ((d_P*rho) + d_h)*0.0002047*fac;
%
% I1 = d_h*(h*(Mdot-Mdot_out) + (SigM(Mdot_out)*Mdot_out*h-SigM(Mdot)*Mdot*h_in) + (SigM(-Mdot)*-Mdot*h-SigM(-Mdot_out)*-Mdot_out*h_out)) - (d_h*Qr) + (rho*(Mdot-Mdot_out));
% I2 = d_P*(h*(Mdot_out-Mdot) + (SigM(Mdot)*Mdot*h_in-SigM(Mdot_out)*Mdot_out*h) + (SigM(-Mdot_out)*-Mdot_out*h_out-SigM(-Mdot)*-Mdot*h)) + (d_P*Qr) + (Mdot-Mdot_out);
%
% P_dot = I1/I3;
% h_dot = I2/I4;
%
% Ac_in = (pi/4)*0.00785^2;
%
% Mddot = (((P_in - P))*(Ac/(L*beta))) - ((Mdot^2)/((rho_in)*Ac_in*L*beta))*50*SigM_scaled(Mdot) + ((Mdot_out^2)/((rho)*Ac*L*beta))*SigM_scaled(Mdot_out);


I1 = d_h*(h*(sum(Mdot)-sum(Mdot_out)) + (sum(SiLU(Mdot_out))*h-sum(SiLU(Mdot).*h_in)) + (sum(SiLU(-Mdot))*h-sum(SiLU(-Mdot_out).*h_out))) - (d_h*Qin) + (rho*(sum(Mdot)-sum(Mdot_out)));
I2 = d_P*(h*(sum(Mdot_out)-sum(Mdot)) + (sum(SiLU(Mdot).*h_in)-sum(SiLU(Mdot_out))*h) + (sum(SiLU(-Mdot_out).*h_out)-sum(SiLU(-Mdot))*h)) + (d_P*Qin) + (sum(Mdot)-sum(Mdot_out));
I3 = ((d_P*rho) + d_h)*Ac*L*beta;
I4 = ((d_P*rho) + d_h)*Ac*L*beta;

P_dot = I1/I3;
h_dot = I2/I4;



%[rho_out, ~, ~] = densityFunc(P_out,h_out);

Ac_in = (pi/4)*0.00785^2;

Mddot = (((P_in - P.*ones(size(P_in,1),1))).*(Ac./(L*beta))) + sum(((Mdot.^2)./(rho_in.*Ac_in.*L*beta)).*SigM_scaled(Mdot)).*ones(size(P_in,1),1) - sum(((Mdot_out.^2)./(rho.*Ac.*L*beta)).*SigM_scaled(Mdot_out)).*ones(size(P_in,1),1) - 0.0001.*((Mdot.^2)./(rho.*(Ac.^2).*L.*beta)).*SigM_scaled(Mdot);

% Mass = rho*Ac*L;


% Mux state derivatives
x_dot  = [P_dot,h_dot,Mddot];


% Mux state derivatives
% x_dot  = [P_dot,h_dot,Mddot,Twdot];
alg_eqs = [];

%% Save Variable Info
symData = symData.setEquations(x_dot, alg_eqs);
symData.saveToFile();

end
