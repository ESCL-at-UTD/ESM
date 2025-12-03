function b = R134a_Density_diff_P_Calculator_vapor_b(p,h)
[~, b,~] = fitPlane(@R134a_Density_diff_P_Calculator_vapor,p,h);
end