function a = R134a_Density_diff_H_Calculator_a(p,h)
[a, ~,~] = fitPlane(@R134a_Density_diff_H_Calculator,p,h);
end
