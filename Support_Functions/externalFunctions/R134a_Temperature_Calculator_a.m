function a = R134a_Temperature_Calculator_a(p,h)
[a, ~,~] = fitPlane(@R134a_Temperature_Calculator,p,h);
end
