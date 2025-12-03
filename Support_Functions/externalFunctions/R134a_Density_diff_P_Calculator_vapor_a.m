function a = R134a_Density_diff_P_Calculator_vapor_a(p,h)
[a, ~,~] = fitPlane(@R134a_Density_diff_P_Calculator_vapor,p,h);
end