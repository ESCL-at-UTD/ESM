function createSimulinkModel()
    % Create a new Simulink model
    modelName = 'my_model';
    if ~bdIsLoaded(modelName)
        new_system(modelName);
    end
    open_system(modelName);

    % Define block names and positions
    positions = {
        [750, 106, 815, 124],      % From block
        [1030, 95, 1105, 115],    % Goto block
        [850, 97, 880, 128],      % Two-Way Connection block
        [940, 113, 970, 127]      % Upstream Port1 block (PMIOPort)
    };
    
    % Add the blocks to the model
    add_block('built-in/From', [modelName '/From'], 'Position', positions{1});
    add_block('built-in/Goto', [modelName '/Goto'], 'Position', positions{2});
    
    % Add the Two-Way Connection block
    add_block('built-in/TwoWayConnection', ...
        [modelName '/Two-Way Connection'], 'Position', positions{3});
    
    % Add the Upstream Port block (PMIOPort)
    add_block('built-in/PMIOPort', [modelName '/Upstream Port1'], 'Position', positions{4});

    % Add connections between blocks
    % Assuming that 'Two-Way Connection' block has two ports
    % Adjust the port numbers as needed, based on the actual block configuration
    add_line(modelName, 'From/1', 'Two-Way Connection/1');   % From to Two-Way Connection input
    add_line(modelName, 'Two-Way Connection/1', 'Goto/1');   % Two-Way Connection output to Goto
    add_line(modelName, 'Two-Way Connection/rconn 1', 'Upstream Port1/rconn 1'); % Goto to Upstream Port (using rconn 1)
end
