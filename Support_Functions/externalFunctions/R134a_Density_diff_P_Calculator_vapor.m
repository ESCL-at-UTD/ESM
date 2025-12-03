function out = R134a_Density_diff_P_Calculator_vapor(p,h)
hv = R134a_Vapor_Enthalpy_Calculator(p);
out = R134a_Density_diff_P_Calculator(p,hv);
