open Common

let print_result (prog, prety, _ir, ty, _env, _constrs) =
    let open Format in
    Settings.if_verbose (fun () ->
        (* Print Program *)
        Format.printf
            "=== Resolved Program: ===\n%a\n\n"
            (Sugar_ast.pp_program) prog;
        (* Print pretype *)
        Option.iter
            (fprintf std_formatter "Pretype: %a\n" Pretype.pp) prety;
        (* Print type *)
        fprintf std_formatter "Type: %a\n" Type.pp ty
    )

(* for IR translation testing *)
let print_ir (prog, _prety, ir, _ty, _env, _constrs) =
    Format.printf
        "=== Resolved Program: ===\n%a\n\n"
        (Sugar_ast.pp_program) prog;
    Format.printf
        "=== Intermediate Representation: ===\n%a\n\n"
        (Ir.pp_program) ir

(* Arguments for the Pat program itself: pairs of the form `--key value`. *)
let rec parse_program_args = function
    | [] -> []
    | key :: value :: rest when String.length key > 2 && String.starts_with ~prefix:"--" key ->
        (String.sub key 2 (String.length key - 2), value) :: parse_program_args rest
    | arg :: _ ->
        Printf.eprintf "Invalid program argument '%s': expected --key value pairs\n" arg;
        exit 1

let process filename is_verbose is_debug should_show_ir should_show_ref_counting should_typecheck_only mode benchmark_count disable_ql use_join liberal_dts raw_program_args disable_print disable_sleep should_time_interpreter () =
    Settings.(set verbose is_verbose);
    Settings.(set debug is_debug);
    Settings.(set show_ir should_show_ir);
    Settings.(set show_ref_counting should_show_ref_counting);
    Settings.(set typecheck_only (should_typecheck_only || benchmark_count >= 0));
    Settings.(set receive_typing_strategy mode);
    Settings.(set benchmark benchmark_count);
    Settings.(set disable_quasilinearity disable_ql);
    Settings.(set join_not_combine use_join);
    Settings.(set liberal_datatypes liberal_dts);
    Settings.(set program_args (parse_program_args raw_program_args));
    Settings.(set no_print disable_print);
    Settings.(set no_sleep disable_sleep);
    Settings.(set time_interpreter should_time_interpreter);
    try
        Frontend.Parse.parse_file filename ()
        |> Frontend.Pipeline.pipeline
        |> print_result
    with
        | e ->
            Errors.format_error e;
            Settings.if_debug (fun () -> Printexc.print_backtrace stderr);
            (exit (1))

let () =
  let open Cmdliner in
  let pat_t = Term.(const process
    $ Arg.(required & pos 0 (some string) None & info [] ~docv:"FILENAME")
    $ Arg.(value & flag & info ["v"; "verbose"] ~doc:"verbose typechecking information")
    $ Arg.(value & flag & info ["d"; "debug"] ~doc:"print debug information")
    $ Arg.(value & flag & info ["ir"] ~doc:"print the translated IR")
    $ Arg.(value & flag & info ["show-ref-counting"] ~doc:"run and print the IR after reference counting insertion")
    $ Arg.(value & flag & info ["t"; "typecheck-only"] ~doc:"skip interpretation; only typecheck")
    $ Arg.(value & opt (enum Settings.ReceiveTypingStrategy.enum) Settings.ReceiveTypingStrategy.Interface & info ["mode"]
      ~docv:"MODE" ~doc:"typechecking mode for receive blocks (allowed: strict, interface, none)")
    $ Arg.(value & opt int (-1) & info ["b"; "benchmark"]
      ~docv:"BENCHMARK" ~doc:"number of repetitions for benchmark; -1 (default) for no benchmarking; implies --typecheck-only")
    $ Arg.(value & flag & info ["q"; "disable-quasilinearity"] ~doc:"disable quasilinearity checking")
    $ Arg.(value & flag & info ["j"; "join-not-combine"] ~doc:"use sequential join for value subterms, rather than requiring disjointness")
    $ Arg.(value & flag & info ["dt"; "liberal-datatypes"] ~doc:"allow data contained in datatypes to be usable (may impact soundness)")
    $ Arg.(value & pos_right 0 string [] & info [] ~docv:"PROGRAM_ARGS"
      ~doc:"arguments for the Pat program, as --key value pairs after a -- separator; read with getArg")
    $ Arg.(value & flag & info ["no-print"] ~doc:"make the print primitive a no-op")
    $ Arg.(value & flag & info ["no-sleep"] ~doc:"make the sleep primitive a no-op")
    $ Arg.(value & flag & info ["time-interpreter"] ~doc:"print the interpreter's running time in milliseconds to stderr")
    $ const ()) in
  let info = Cmd.info "pat" ~doc:"Typechecker and interpreter for the Pat programming language" in
  Cmd.v info pat_t
  |> Cmd.eval
  |> exit
