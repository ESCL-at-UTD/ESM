
function c = R134a_Temp_Calc_liquid_c(p,h)
[~,c] = fitLine(@R134a_Temp_Calc_liquid,p);
end
