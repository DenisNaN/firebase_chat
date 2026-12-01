import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_event.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_state.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _checkPasswordController = TextEditingController();

  bool _isLogin = true;
  final _loginFormKey = GlobalKey<FormState>();
  final _signUpFormKey = GlobalKey<FormState>();

  void _toggleAuthMode() {
    setState(() => _isLogin = !_isLogin);
  }

  @override
  Widget build(BuildContext context) {
    final isOffline =
        context.watch<NetworkCubit>().state == NetworkStatus.disconnected;
    return Scaffold(
      body: Column(
        children: [
          SizedBox(height: kToolbarHeight),
          OfflineBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: BlocListener<AuthBloc, AuthState>(
                listener: (context, state) {
                  if (state is AuthError) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.redAccent,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) =>
                      FadeTransition(opacity: animation, child: child),
                  child: Form(
                    key: _isLogin ? _loginFormKey : _signUpFormKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _isLogin ? 'Вход в чат' : 'Регистрация',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextFormField(
                                validator: (value) {
                                  if (value == '') {
                                    return 'Поле должно быть заполнено';
                                  }
                                  return null;
                                },
                                controller: _emailController,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                ),
                              ),
                              if (!_isLogin)
                                TextFormField(
                                  validator: (value) {
                                    if (value == '') {
                                      return 'Поле должно быть заполнено';
                                    }
                                    return null;
                                  },
                                  controller: _nameController,
                                  decoration: const InputDecoration(
                                    labelText: 'Имя',
                                  ),
                                ),
                              TextFormField(
                                validator: (value) {
                                  if (value == '') {
                                    return 'Поле должно быть заполнено';
                                  }
                                  if (!_isLogin &&
                                      value !=
                                          _checkPasswordController.text
                                              .trim()) {
                                    return 'Пароль не совпадает';
                                  }
                                  return null;
                                },
                                controller: _passwordController,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Пароль',
                                ),
                              ),
                              if (!_isLogin)
                                TextFormField(
                                  validator: (value) {
                                    if (value == '') {
                                      return 'Поле должно быть заполнено';
                                    }
                                    if (value !=
                                        _passwordController.text.trim()) {
                                      return 'Пароль не совпадает';
                                    }
                                    return null;
                                  },
                                  controller: _checkPasswordController,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Повторите пароль',
                                  ),
                                ),
                              const SizedBox(height: 20),
                              BlocBuilder<AuthBloc, AuthState>(
                                builder: (context, state) {
                                  return ElevatedButton(
                                    onPressed: isOffline
                                        ? null
                                        : state is AuthLoading
                                        ? null
                                        : () {
                                            if (_isLogin) {
                                              if (_loginFormKey.currentState
                                                      ?.validate() ??
                                                  false) {
                                                context.read<AuthBloc>().add(
                                                  AuthSignInRequested(
                                                    _emailController.text
                                                        .trim(),
                                                    _passwordController.text
                                                        .trim(),
                                                  ),
                                                );
                                              }
                                            } else {
                                              if (_signUpFormKey.currentState
                                                      ?.validate() ??
                                                  false) {
                                                context.read<AuthBloc>().add(
                                                  AuthSignUpRequested(
                                                    _emailController.text
                                                        .trim(),
                                                    _passwordController.text
                                                        .trim(),
                                                    _nameController.text.trim(),
                                                  ),
                                                );
                                              }
                                            }
                                            return;
                                          },
                                    child: state is AuthLoading
                                        ? SizedBox(
                                            height: 24,
                                            width: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 3,
                                            ),
                                          )
                                        : Text(
                                            _isLogin
                                                ? 'Войти'
                                                : 'Зарегистрировать',
                                          ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            _toggleAuthMode();
                          },
                          child: Text(_isLogin ? 'Регистрация' : 'Вход'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
