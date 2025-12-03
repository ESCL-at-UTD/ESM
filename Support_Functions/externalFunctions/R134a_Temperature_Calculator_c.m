
function c = R134a_Temperature_Calculator_c(p,h)
[~, ~,c] = fitPlane(@R134a_Temperature_Calculator,p,h);
end