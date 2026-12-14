# Validate the entire batch before emitting any Azure Pipelines logging commands.
[ $names[] as $name
  | .[$name] as $output
  | if ($name | test("^[A-Za-z_][A-Za-z0-9_]*\\z"))
       and ($output.sensitive == false)
       and ($output.value | type == "string")
       and ($output.value | test("^[A-Za-z0-9_.()-]+\\z"))
    then "##vso[task.setvariable variable=TF_OUT_\($name)]\($output.value)"
    else error("Expected a non-sensitive application resource name")
    end
] | .[]
