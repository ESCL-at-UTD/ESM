function a = R134a_Liquid_Density_Calculator_a(p)
[a, ~] = fitLine(@R134a_Liquid_Density_Calculator,p);
end