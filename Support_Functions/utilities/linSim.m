classdef linSim
    %UNTITLED6 Summary of this class goes here
    %   Detailed explanation goes here

    properties
        tstart;
        tend;
        dt;
        x_init;
        x;
        t;
        u;
        extern_functions;
        extern_vals;
        indicies;
        params;
        method;
        num_coeff;
        x_bar;
        u_bar;
        TTT_name;
    end

    methods
        function obj = linSim(lin_struct)
            obj.tstart = lin_struct.tstart;
            obj.tend = lin_struct.tend;
            obj.dt = lin_struct.dt;
            obj.t = obj.tstart:obj.dt:obj.tend;
            obj.x_init = lin_struct.x_init;
            obj.x_bar = lin_struct.x_bar;
            obj.u_bar= lin_struct.u_bar;
            obj.x = zeros(length(obj.x_init),length(obj.t));
            obj.u = zeros(lin_struct.num_inputs,length(obj.t));
      
            obj.extern_functions = lin_struct.extern_functions;
            obj.extern_vals = zeros(length(obj.extern_functions),1) ;
            obj.indicies = lin_struct.indicies;
            obj.method = lin_struct.method;
            obj.params = lin_struct.params;
            obj.num_coeff = lin_struct.numCoeff;
            obj.TTT_name = char(lin_struct.TTT_name);


        end

        function obj  = sim(obj,u)

            numCoeff = obj.num_coeff;

            obj.u = u;
      
            for i = 1:length(obj.extern_functions)
                % extern_inputs = num2cell(obj.x_init(obj.indicies{i}));
                % handle = obj.extern_functions{i};
                % value = handle(extern_inputs{:});
                % obj.extern_vals(i,1) = value;
                extern_inputs = num2cell(obj.x_init(obj.indicies{i}));
                value = externalFunctionWrapper(obj.extern_functions{i},extern_inputs);
                % value = feval(obj.funcHandles{i},extern_inputs{:});
                % value = obj.funcHandles{i}(extern_inputs{:});
                obj.extern_vals(i,1) = value;

            end




            extern_lin_coef_vals = []; % Store different-sized coefficients
            for i = 1:numel(numCoeff)
                if(numCoeff(i) > 0)
                    extern_inputs = num2cell(obj.x_bar(obj.indicies{i}));
                    num_inputs = length(obj.indicies{i});
                    extern_lin_coef_vals = [extern_lin_coef_vals; fitHyperplane(obj.extern_functions{i}, extern_inputs,num_inputs)];
                end
            end

       

            A_handle = str2func([obj.TTT_name '_A_func']);
            
            in1 = obj.params;
            in2 = extern_lin_coef_vals.';
            in3 = obj.x_bar.';
            in4 = obj.extern_vals.';
            in5 = obj.u_bar.';

            A = A_handle(in1,in2,in3,in4,in5);

            B_handle = str2func([obj.TTT_name '_B_func']);
            B = B_handle(in1,in2,in3,in4,in5);
            I = eye(size(A));

            nonlin_handle = str2func([obj.TTT_name '_xdot_func']);
            f_bar = nonlin_handle(in1,in3,in4,in5);



            if obj.method == "Foreward"

                
                % 
                % t_lin = obj.t;
                % 
                % obj.x(:,1) = obj.x_init;
                % dt = obj.dt;
                % 
                % constant = (dt*f_bar.'-dt*A*x_bar.'-dt*B*u_bar.');
                % 
                % A_prime = I+dt*A;
                % % rho = max(abs(eig(A_prime))); % Spectral radius
                % % if rho < 1
                % %     disp('Stable A');
                % % else
                % %     disp('Unstable A');
                % % end
                % 
                % for i = 1:numel(t_lin)-1
                %     x_i = x_lin(:,i);
                %     u_i = obj.u(:,i);
                %     x_lin(:,i+1) = A_prime*x_i + obj.dt*B*u_i +constant;
                % end

            elseif obj.method == "Backward"


                % eigenvalues = eig(A);  % Compute eigenvalues of A
                % lambda_max = max(abs(real(eigenvalues)));  % Largest absolute real part
                % dt_max = 2 / lambda_max;
                

                t_lin = obj.t;
                obj.x = zeros(numel(obj.x_bar),numel(t_lin));

                constant = (obj.dt*f_bar.'-obj.dt*A*obj.x_bar-obj.dt*B*obj.u_bar);


                M = I-obj.dt*A;
                obj.x(:,1) = obj.x_init;

                for i = 1:numel(t_lin)-1
                    x_i = obj.x(:,i);
                    u_ip1 = obj.u(:,i+1);         %   u_ip1 = u_lin(:,i+1);
                    b = (x_i + obj.dt*B*u_ip1 + constant);
                    obj.x(:,i+1) = M \ b;


                    if any(isnan(obj.x) | isinf(obj.x))
                        disp('NaN or Inf detected. Exiting...');
                        break;
                    end
                end

            else
                error("Invalid method, choose either Foreward or Backward")

            end

        end

        function plot(obj)
      
           
            for i = 1:length(obj.x_init)
                figure();
                stairs(obj.t,obj.x(i,:));
            end


        end


    end


end
