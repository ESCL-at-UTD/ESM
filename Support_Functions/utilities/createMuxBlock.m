function createMuxBlock(blockPath)
    tags = get_param(blockPath, 'UserData');
if iscell(tags) && iscell(tags{1})
    tags = [tags{:}];
end
    % 🔧 Enforce that 'tags' is a cell array of strings
    if ischar(tags)
        tags = {tags};
    elseif isstring(tags)
        tags = cellstr(tags);
    end

    if isempty(tags)
        errordlg('No tags selected. Please click "Select Tags" first.');
        return;
    end

    % Generate unique subsystem name
    model = bdroot(blockPath);
    baseName = 'MuxFrom';
    i = 1;
    while ~isempty(find_system(model, 'SearchDepth', 1, 'Name', [baseName num2str(i)]))
        i = i + 1;
    end
    newName = [baseName num2str(i)];

    newBlockPath = add_block('built-in/Subsystem', [model '/' newName], ...
                             'MakeNameUnique', 'on', ...
                             'Position', [400 100+(i-1)*150 600 200+(i-1)*150]);

    rebuildSelectorSubsystem(newBlockPath, tags);
end
