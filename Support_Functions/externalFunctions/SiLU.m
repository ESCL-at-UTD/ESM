function y = SiLU(x)

y = x./(1 + exp(-100.*x));
% y = x./(1 + exp(-1000000.*x));

end