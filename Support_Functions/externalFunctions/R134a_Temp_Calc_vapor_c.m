function a = R134a_Temp_Calc_vapor_c(p,h)
[~, a] = fitLine(@R134a_Temp_Calc_vapor,p);
end



