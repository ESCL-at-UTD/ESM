
function b = R134a_Temperature_Calculator_b(p,h)
[~, b,~] = fitPlane(@R134a_Temperature_Calculator,p,h);
end
