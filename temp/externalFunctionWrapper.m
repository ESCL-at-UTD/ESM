function out = externalFunctionWrapper(funcStr,inputs)
% Generated function to call all functions in the specified folder

 switch funcStr
 
   case 'LipschitzSqrt' 
     out = LipschitzSqrt(inputs{1});
 
   case 'R134a_Density_Calculator' 
     out = R134a_Density_Calculator(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_H_Calculator' 
     out = R134a_Density_diff_H_Calculator(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_H_Calculator_a' 
     out = R134a_Density_diff_H_Calculator_a(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_H_Calculator_b' 
     out = R134a_Density_diff_H_Calculator_b(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_H_Calculator_c' 
     out = R134a_Density_diff_H_Calculator_c(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_H_Calculator_liquid' 
     out = R134a_Density_diff_H_Calculator_liquid(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_H_Calculator_vapor' 
     out = R134a_Density_diff_H_Calculator_vapor(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator' 
     out = R134a_Density_diff_P_Calculator(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_a' 
     out = R134a_Density_diff_P_Calculator_a(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_b' 
     out = R134a_Density_diff_P_Calculator_b(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_c' 
     out = R134a_Density_diff_P_Calculator_c(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_liquid' 
     out = R134a_Density_diff_P_Calculator_liquid(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_vapor' 
     out = R134a_Density_diff_P_Calculator_vapor(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_vapor_a' 
     out = R134a_Density_diff_P_Calculator_vapor_a(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_vapor_b' 
     out = R134a_Density_diff_P_Calculator_vapor_b(inputs{1},inputs{2});
 
   case 'R134a_Density_diff_P_Calculator_vapor_c' 
     out = R134a_Density_diff_P_Calculator_vapor_c(inputs{1},inputs{2});
 
   case 'R134a_Liquid_Density_Calculator' 
     out = R134a_Liquid_Density_Calculator(inputs{1});
 
   case 'R134a_Liquid_Density_Calculator_a' 
     out = R134a_Liquid_Density_Calculator_a(inputs{1});
 
   case 'R134a_Liquid_Density_Calculator_b' 
     out = R134a_Liquid_Density_Calculator_b(inputs{1});
 
   case 'R134a_Liquid_Enthalpy_Calculator' 
     out = R134a_Liquid_Enthalpy_Calculator(inputs{1});
 
   case 'R134a_Liquid_Enthalpy_Calculator_a' 
     out = R134a_Liquid_Enthalpy_Calculator_a(inputs{1});
 
   case 'R134a_Liquid_Enthalpy_Calculator_b' 
     out = R134a_Liquid_Enthalpy_Calculator_b(inputs{1});
 
   case 'R134a_Liquid_Enthalpy_Derivative_Calculator' 
     out = R134a_Liquid_Enthalpy_Derivative_Calculator(inputs{1});
 
   case 'R134a_Temp_Calc_liquid' 
     out = R134a_Temp_Calc_liquid(inputs{1},inputs{2});
 
   case 'R134a_Temp_Calc_liquid_a' 
     out = R134a_Temp_Calc_liquid_a(inputs{1},inputs{2});
 
   case 'R134a_Temp_Calc_liquid_c' 
     out = R134a_Temp_Calc_liquid_c(inputs{1},inputs{2});
 
   case 'R134a_Temp_Calc_vapor' 
     out = R134a_Temp_Calc_vapor(inputs{1},inputs{2});
 
   case 'R134a_Temp_Calc_vapor_a' 
     out = R134a_Temp_Calc_vapor_a(inputs{1},inputs{2});
 
   case 'R134a_Temp_Calc_vapor_c' 
     out = R134a_Temp_Calc_vapor_c(inputs{1},inputs{2});
 
   case 'R134a_Temperature_Calculator' 
     out = R134a_Temperature_Calculator(inputs{1},inputs{2});
 
   case 'R134a_Temperature_Calculator_a' 
     out = R134a_Temperature_Calculator_a(inputs{1},inputs{2});
 
   case 'R134a_Temperature_Calculator_b' 
     out = R134a_Temperature_Calculator_b(inputs{1},inputs{2});
 
   case 'R134a_Temperature_Calculator_c' 
     out = R134a_Temperature_Calculator_c(inputs{1},inputs{2});
 
   case 'R134a_Vapor_Density_Calculator' 
     out = R134a_Vapor_Density_Calculator(inputs{1});
 
   case 'R134a_Vapor_Density_Calculator_a' 
     out = R134a_Vapor_Density_Calculator_a(inputs{1},inputs{2});
 
   case 'R134a_Vapor_Density_Calculator_b' 
     out = R134a_Vapor_Density_Calculator_b(inputs{1},inputs{2});
 
   case 'R134a_Vapor_Enthalpy_Calculator' 
     out = R134a_Vapor_Enthalpy_Calculator(inputs{1});
 
   case 'R134a_Vapor_Enthalpy_Derivative_Calculator' 
     out = R134a_Vapor_Enthalpy_Derivative_Calculator(inputs{1});
 
   case 'R134a_Viscocity' 
     out = R134a_Viscocity(inputs{1},inputs{2});
 
   case 'R134a_quality' 
     out = R134a_quality(inputs{1},inputs{2});
 
   case 'SiLU' 
     out = SiLU(inputs{1});
 
   case 'SigM' 
     out = SigM(inputs{1});
 
   case 'SigM_scaled' 
     out = SigM_scaled(inputs{1});
 
   case 'densityFunc' 
     out = densityFunc(inputs{1},inputs{2});
 
   case 'reynoldsNumber' 
     out = reynoldsNumber(inputs{1},inputs{2},inputs{3},inputs{4});
 
   case 'rho_a' 
     out = rho_a(inputs{1},inputs{2});
 
   case 'rho_b' 
     out = rho_b(inputs{1},inputs{2});
 
   case 'rho_c' 
     out = rho_c(inputs{1},inputs{2});
 
   case 'tanh_sq' 
     out = tanh_sq(inputs{1});

   otherwise
     out = -1;
 end

end
