function a = R134a_Temp_Calc_liquid_a(p,h)
[a, ~] = fitLine(@R134a_Temp_Calc_liquid,p);
end
