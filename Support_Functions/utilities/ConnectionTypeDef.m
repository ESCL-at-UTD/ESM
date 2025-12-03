classdef ConnectionTypeDef
    properties
        type_name
        requirements 
        
    end
    methods
        function obj = ConnectionTypeDef(name,requirements)
            obj.type_name = name;
            obj.requirements = requirements;
            
        end
    end
end