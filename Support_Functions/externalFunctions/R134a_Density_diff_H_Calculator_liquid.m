function out = R134a_Density_diff_H_Calculator_liquid(p,h)
hl = R134a_Liquid_Enthalpy_Calculator(p);
out = R134a_Density_diff_H_Calculator(p,hl);
