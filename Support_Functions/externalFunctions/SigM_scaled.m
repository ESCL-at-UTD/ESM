function y = SigM_scaled(x)

y = (2./(1 + exp(-100.*x))) - 1;
% y = (2./(1 + exp(-1000.*x))) - 1;

end