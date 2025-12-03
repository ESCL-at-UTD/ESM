function c = R134a_Density_diff_P_Calculator_vapor_c(p,h)
[~, ~,c] = fitPlane(@R134a_Density_diff_P_Calculator_vapor,p,h);
end