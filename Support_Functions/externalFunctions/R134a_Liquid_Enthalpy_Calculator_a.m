function a = R134a_Liquid_Enthalpy_Calculator_a(p)
[a, ~] = fitLine(@R134a_Liquid_Enthalpy_Calculator,p);
end