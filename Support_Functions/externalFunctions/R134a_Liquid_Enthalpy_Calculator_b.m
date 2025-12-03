function b = R134a_Liquid_Enthalpy_Calculator_b(p)
[~, b] = fitLine(@R134a_Liquid_Enthalpy_Calculator,p);
end