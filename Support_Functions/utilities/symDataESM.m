classdef symDataESM < handle
    properties
        name
        input
        parameter
        extern
        state
        upstream
        downstream
        alg
        x_dot
        alg_eqs
        upConnections
        downConnections
  
    end

    methods
        function obj = symDataESM(component_name)
            % Constructor to initialize var_info
            obj.name = component_name;
           

            obj.input.sym = sym([]); obj.input.size = 0; obj.input.names = [];
            obj.parameter.sym = sym([]); obj.parameter.size = 0; obj.parameter.names = [];
            obj.extern.sym = sym([]); obj.extern.size = 0; obj.extern.handle = [];
            obj.extern.funcIn = [""]; obj.extern.linFlag = [""]; obj.extern.names = [];
            obj.state.sym = sym([]); obj.state.size = 0; obj.state.names =[];
            obj.upstream.sym = sym([]); obj.upstream.size = 0; obj.upstream.names = []; obj.upstream.units = [];
            obj.downstream.sym = sym([]); obj.downstream.size = 0; obj.downstream.names = []; 
            % obj.downstream.units = [];
            obj.alg.sym = sym([]); obj.alg.size = 0;

            % obj.open_connections= {};
            
        
        end

        function obj = addESMsym(obj, variableType, varString, options)
            % Add a new variable of a given type
            validTypes = ["input", "parameter", "extern", "state", "upstream", "downstream", "alg"];
            if ~ismember(variableType, validTypes)
                error("Error: variableType not in whitelist");
            end

            if variableType == "input"
                obj.input.names = [obj.input.names, varString];
            elseif variableType == "parameter"
                obj.parameter.names = [obj.parameter.names, varString];
            elseif variableType == "extern"
                obj.extern.names = [obj.extern.names, varString];
            elseif variableType == "state"
                obj.state.names = [obj.state.names, varString];
            elseif variableType == "upstream"
                obj.upstream.names = [obj.upstream.names, varString];
                % obj.upstream.units = [obj.upstream.units, options];
                
            elseif variableType == "downstream"
                obj.downstream.names = [obj.downstream.names, varString];
                % obj.downstream.units = [obj.downstream.units, options];
            end

            % Convert to lowercase and ensure valid field name
            field = lower(variableType);
            field = matlab.lang.makeValidName(field);

            % Check if the field exists in the object
            if ~isprop(obj, field)
                error("Field '%s' does not exist in symDataESM object.", field);
            end

            if isempty(obj.(field).sym)
                obj.(field).sym = sym(append(obj.name, "_", variableType));
            end

            % Update size and symbolic variable for the field
            obj.(field).size = obj.(field).size + 1;
            obj.(field).sym = sym(append(obj.name, "_", variableType), [1, obj.(field).size]);

            % Assign the new symbolic variable to the caller's workspace
            assignin('caller', varString, obj.(field).sym(obj.(field).size));

            % Handle 'extern' specific options if provided
            if nargin > 2 && variableType == "extern"
                if isfield(options, 'Handle') && isfield(options, 'Inputs') && isfield(options, 'LinFlag')
                    obj.extern.handle{obj.extern.size} = func2str(options.Handle);
                    obj.extern.funcIn(obj.extern.size) = join(string(options.Inputs), " ");
                    obj.extern.linFlag(obj.extern.size) = options.LinFlag;
                else
                    error("Missing required options for extern");
                end

            end
            % % Save the object automatically after modifying it
            % saveToFile(obj);
        end


        function obj = addConnections(obj, options)
 
          
           obj.upConnections = options.upConnections;
           obj.downConnections = options.downConnections;
          

           


        end



        function saveToFile(obj)
            % Save object to file
            save(fullfile(pwd, 'temp', obj.name), 'obj');
        end

        function obj = loadFromFile(component_name)
            % Load saved object from file
            data = load(fullfile(pwd, 'temp', component_name), 'obj');
            obj = data.obj;
        end

        function obj = setEquations(obj, x_dot, alg_eqs)
            obj.x_dot = x_dot;
            obj.alg_eqs = alg_eqs;
        end
    end
end
