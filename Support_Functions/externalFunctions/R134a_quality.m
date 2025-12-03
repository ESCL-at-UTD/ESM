function out = R134a_quality(p,h)
h_in = h;
h_l = R134a_Liquid_Enthalpy_Calculator(p);
h_g = R134a_Vapor_Enthalpy_Calculator(p);
qV = (1-((h_in-h_l)/(h_g-h_l)));
out =  max(0,min(1,qV));

% Q_lin = qV/(1+exp(-k*(qV))) - (qV-1)/(1+exp(-k*(qV-1)));;
