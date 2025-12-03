function [b] = rho_b(p,h)
[~, b,~] = fitPlane(@densityFunc,p,h);
end