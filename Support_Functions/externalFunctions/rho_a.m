function [a] = rho_a(p,h)
[a, ~,~] = fitPlane(@densityFunc,p,h);
end