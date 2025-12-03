function Density_Calc = R134a_Vapor_Density_Calculator(p)
hv = R134a_Vapor_Enthalpy_Calculator(p);
Density_Calc = R134a_Density_Calculator(p,hv);
