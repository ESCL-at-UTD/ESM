function [a] = R134a_Vapor_Density_Calculator_a(p,h)
[a, ~] = fitLine(@R134a_Vapor_Density_Calculator,p);
end