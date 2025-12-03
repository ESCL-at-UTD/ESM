
function c = R134a_Density_diff_P_Calculator_c(p,h)
[~, ~,c] = fitPlane(@R134a_Density_diff_P_Calculator,p,h);
end