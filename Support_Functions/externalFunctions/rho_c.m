function [c] = rho_c(p,h)
[~, ~,c] = fitPlane(@densityFunc,p,h);
end