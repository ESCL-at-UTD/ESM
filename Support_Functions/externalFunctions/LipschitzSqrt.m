function y = LipschitzSqrt(x)

y = x./(((10^-5) + x.^2).^(1/4));

end