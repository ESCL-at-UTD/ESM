function b = R134a_Liquid_Density_Calculator_b(p)
[~, b] = fitLine(@R134a_Liquid_Density_Calculator,p);
end