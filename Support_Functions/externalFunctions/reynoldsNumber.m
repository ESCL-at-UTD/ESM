function Re = reynoldsNumber(rho,Tr,mdot,D)

    Ac = (pi/4).*D.^2;

    Mu = refViscocity(rho,Tr);

    Re = (mdot.*D)./(rho.*Ac.*Mu.*10^-6);



% Viscosity
function Mu = refViscocity(rho,Tr)


% Dilute-gas limit viscosity term

f1 = -17.2940;
f2 = 11.15987;
f3 = 292.165;
f4 = -0.296506;

G_mu = f1.*Tr.*exp(-2.*Tr.^(1/3)) + (f2+f3.*exp(-Tr.^(1/3)))./(Tr.^(1/3)) + f4.*exp(-1./(Tr.^(1/3)));

Mu0 = (Tr.^0.5)./G_mu;


% Initial-density dependence viscosity term

M = 102.032*10^-3; % g/mol --> kg/mol
epsillon = 277.99; % Kelvin
sigma = 0.48499*10^-9; % nm --> m
Na = 6.02214076*10^23; % mol^-1

b0 = -19.572881;
b1 = 219.73999;
b2 = -1015.3226;
b3 = 2471.0125;
b4 = -3375.1717;
b5 = 2491.6597;
b6 = -787.26086;
b7 = 14.085455;
b8 = -0.34664158;

B_mu_star = b0 + b1.*(Tr./epsillon).^(-0.25) + b2.*(Tr./epsillon).^(-0.25*2) + b3.*(Tr./epsillon).^(-0.25*3) + b4.*(Tr./epsillon).^(-0.25*4) + b5.*(Tr./epsillon).^(-0.25*5) + b6.*(Tr./epsillon).^(-0.25*6) + b7.*(Tr./epsillon).^(-2.5) + b8.*(Tr./epsillon).^(-5.5);

B_mu = (B_mu_star.*Na*(sigma.^3))./M;

Mu1 = B_mu.*Mu0;



% Residual term

rho_c = 511.9; %kg/m3
Tr_c = 374.21; %Kelvin


c0 = -0.19049809;
c1 = 14.914096;
c2 = 2.1132461;
c3 = 1.8611635*10^-5;


delta_Mu = ((rho./rho_c).^(2/3)).*((Tr./Tr_c).^0.5).*(c0 + (c1.*(rho./rho_c)) + c2.*(((rho./rho_c).^4)./(Tr./Tr_c)) + c3.*(((rho./rho_c).^14)./(Tr./Tr_c).^2));


% Viscosity

Mu = Mu0 + Mu1.*rho + delta_Mu;


end


end



