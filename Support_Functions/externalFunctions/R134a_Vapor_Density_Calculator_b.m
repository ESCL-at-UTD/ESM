function [b] = R134a_Vapor_Density_Calculator_b(p,h)
[~, b] = fitLine(@R134a_Vapor_Density_Calculator,p);
end