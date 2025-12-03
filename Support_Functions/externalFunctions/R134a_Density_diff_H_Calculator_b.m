function b = R134a_Density_diff_H_Calculator_b(p,h)
[~,b,~] = fitPlane(@R134a_Density_diff_H_Calculator,p,h);
end
